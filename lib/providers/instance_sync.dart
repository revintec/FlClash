import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:fl_clash/common/app_localizations.dart';
import 'package:fl_clash/common/app_update.dart';
import 'package:fl_clash/common/backup.dart';
import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/dialog.dart';
import 'package:fl_clash/common/system.dart';
import 'package:fl_clash/common/task_pool.dart';
import 'package:fl_clash/database/usage_exchange.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/l10n/l10n.dart';
import 'package:fl_clash/providers/action.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show TextSpan;
import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'generated/instance_sync.g.dart';

const _channel = MethodChannel('flclash/instance-sync');
const defaultSyncPort = 7889;
const instanceSyncProtocolVersion = '1.0';
typedef SyncPeer = ({String address, String secret});
typedef SyncReceiver = ({int port, String secret, bool enabled});
typedef SyncMeter = ({int used, int limit, bool editable});
typedef SyncPreview = ({SyncPeerResult result, SyncMeter? meter});
typedef SyncPeerResult = ({
  SyncSnapshotResult status,
  String? version,
  String? protocol,
});

@riverpod
String syncAppVersion(Ref ref) {
  final package = globalState.packageInfo;
  return '${installedVersionName(package.version)}+${package.buildNumber}';
}

String? syncFailureReason(
  AppLocalizations l,
  SyncSnapshotResult result, [
  String? protocol,
]) => switch (result) {
  SyncSnapshotResult.applied => null,
  SyncSnapshotResult.versionMismatch => l.syncVersionMismatch(
    instanceSyncProtocolVersion,
    protocol == null || protocol.isEmpty ? l.unknown : protocol,
  ),
  SyncSnapshotResult.versionUnavailable => l.syncVersionUnavailable,
  SyncSnapshotResult.blockLocalDestinationsRequired => l.syncSettingRequired(
    l.blockLocalDestinations,
  ),
  SyncSnapshotResult.quotaUnavailable => l.syncQuotaUnavailable,
  SyncSnapshotResult.invalidSnapshot => l.invalidBackupFile,
  SyncSnapshotResult.failed => l.syncApplyFailed,
  SyncSnapshotResult.noReply => l.syncNotAcknowledged,
};

class SyncSettings {
  const SyncSettings({
    this.receiver,
    this.peers = const [],
    this.warnings = const {},
  });

  final SyncReceiver? receiver;
  final List<SyncPeer> peers;
  final Map<String, int> warnings;

  SyncSettings withWarning(SyncPeer peer, int bytes) => SyncSettings(
    receiver: receiver,
    peers: peers,
    warnings: {...warnings, peer.address: bytes},
  );

  String encode() => jsonEncode({
    if (receiver case final r?)
      'receiver': {'port': r.port, 'secret': r.secret, 'enabled': r.enabled},
    'peers': [
      for (final p in peers)
        {
          'address': p.address,
          'secret': p.secret,
          if ((warnings[p.address] ?? 0) > 0) 'warnAt': warnings[p.address],
        },
    ],
  });

  factory SyncSettings.decode(String raw) {
    final map = jsonDecode(raw) as Map;
    final r = map['receiver'] as Map?;
    return SyncSettings(
      receiver: r == null
          ? null
          : (
              port: r['port'] as int,
              secret: r['secret'] as String,
              enabled: r['enabled'] as bool,
            ),
      warnings: {
        for (final p in map['peers'] as List)
          if (p['warnAt'] case final int bytes when bytes > 0)
            p['address'] as String: bytes,
      },
      peers: [
        for (final p in map['peers'] as List)
          (address: p['address'] as String, secret: p['secret'] as String),
      ],
    );
  }
}

String newSyncSecret() {
  final random = Random.secure();
  return base64UrlEncode(List.generate(32, (_) => random.nextInt(256)));
}

Uri? syncAddress(String value) {
  try {
    if (value.contains(RegExp(r'[\s/?#@]'))) return null;
    final uri = Uri.parse('tcp://$value');
    return uri.host.isNotEmpty &&
            uri.hasPort &&
            uri.port > 0 &&
            uri.port <= 65535
        ? uri
        : null;
  } on FormatException {
    return null;
  }
}

@Riverpod(keepAlive: true)
class SyncStatus extends _$SyncStatus {
  @override
  String build() => 'off';

  void update(String value) => state = value;
}

Duration? _noRetry(int retryCount, Object error) => null;

@riverpod
List<String> usageDestinations(Ref ref) {
  if (!system.isMacOS || safeModeBuild) return const [];
  return [
    for (final p
        in ref.watch(instanceSyncProvider).value?.peers ?? const <SyncPeer>[])
      p.address,
  ];
}

Future<String> queryPeerUsage(SyncPeer peer, String query) async {
  final uri = syncAddress(peer.address);
  if (safeModeBuild || uri == null) {
    throw const FormatException('Invalid sync destination');
  }
  final page = await _channel.invokeMethod<String>('queryUsage', {
    'host': uri.host,
    'port': uri.port,
    'secret': peer.secret,
    'query': query,
  });
  if (page == null) throw StateError('Usage history unavailable');
  return page;
}

@Riverpod(keepAlive: true, retry: _noRetry)
class InstanceSync extends _$InstanceSync {
  bool _alertOpen = false;

  Future<void> _alertReceiver(
    SyncSnapshotResult status,
    String? sender, [
    String? protocol,
  ]) async {
    if (_alertOpen || globalState.navigatorKey.currentContext == null) return;
    final l = currentAppLocalizations;
    final versions = l.syncVersions(
      sender ?? l.unknown,
      ref.read(syncAppVersionProvider),
    );
    _alertOpen = true;
    try {
      await dialogs.showAlert(
        title: l.syncFailed,
        message: TextSpan(
          text: '${syncFailureReason(l, status, protocol)}\n$versions',
        ),
      );
    } finally {
      _alertOpen = false;
    }
  }

  @override
  Future<SyncSettings> build() async {
    if (safeModeBuild) return const SyncSettings();
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'status':
          ref
              .read(syncStatusProvider.notifier)
              .update(call.arguments as String);
          return null;
        case 'apply':
          SyncSnapshotResult result;
          final args = call.arguments as Map;
          try {
            final quota = decodeSyncQuotaChange(args['options'] as String);
            result = await ref
                .read(backupActionProvider.notifier)
                .receiveSnapshot(args['path'] as String, quota);
          } on FormatException {
            result = SyncSnapshotResult.invalidSnapshot;
          } on BackupException {
            result = SyncSnapshotResult.invalidSnapshot;
          } catch (_) {
            result = SyncSnapshotResult.failed;
          }
          if (result != SyncSnapshotResult.applied && ref.mounted) {
            unawaited(_alertReceiver(result, args['sender'] as String?));
          }
          return result.reply;
        case 'versionMismatch':
          final peer = call.arguments as Map?;
          unawaited(
            _alertReceiver(
              SyncSnapshotResult.versionMismatch,
              peer?['version'] as String?,
              peer?['syncVersion'] as String?,
            ),
          );
          return null;
        case 'editQuota':
          try {
            final change = decodeSyncQuotaChange(call.arguments as String);
            if (change.reset == (change.limit != null) ||
                !ref.read(initProvider) ||
                ref.read(safeModeProvider)) {
              return SyncSnapshotResult.failed.reply;
            }
            await ref
                .read(usageImporterProvider)
                .changeQuota(limit: change.limit, reset: change.reset);
            return SyncSnapshotResult.applied.reply;
          } catch (_) {
            return SyncSnapshotResult.failed.reply;
          }
        case 'readQuota':
          final meter = await ref.read(usageImporterProvider).readMeter();
          return meter == null
              ? null
              : jsonEncode({
                  'used': meter.used,
                  'limit': meter.limit,
                  'editable': true,
                });
        case 'readUsage':
          return serveUsageQuery(
            ref.read(usageDatabaseProvider),
            call.arguments as String,
          );
        default:
          throw MissingPluginException();
      }
    });
    ref.onDispose(() {
      _channel.setMethodCallHandler(null);
      _channel.invokeMethod<void>('configure').ignore();
    });
    final raw = await _channel.invokeMethod<String>('load');
    final settings = raw == null
        ? const SyncSettings()
        : SyncSettings.decode(raw);
    if (ref.mounted) await _configure(settings.receiver);
    return settings;
  }

  Future<void> _configure(SyncReceiver? receiver) =>
      _channel.invokeMethod('configure', {
        if (receiver != null && receiver.enabled) ...{
          'port': receiver.port,
          'secret': receiver.secret,
          'version': ref.read(syncAppVersionProvider),
          'syncVersion': instanceSyncProtocolVersion,
        },
      });

  Future<void> save(SyncSettings settings) async {
    if (safeModeBuild) return;
    final previous = state.requireValue;
    await _channel.invokeMethod<void>('save', settings.encode());
    if (!ref.mounted) return;
    if (settings.receiver != previous.receiver) {
      await _configure(settings.receiver);
    }
    state = AsyncData(settings);
  }

  Future<void> saveWarning(SyncPeer peer, int warning) async {
    final latest = state.requireValue;
    if (latest.peers.contains(peer) &&
        (latest.warnings[peer.address] ?? 0) != warning) {
      await save(latest.withWarning(peer, warning));
    }
  }

  Future<Map<String, String>?> _request(
    SyncPeer peer,
    String method, [
    Map<String, String>? fields,
  ]) async {
    final uri = syncAddress(peer.address);
    if (safeModeBuild || uri == null) return null;
    try {
      return await _channel.invokeMapMethod<String, String>(method, {
        'host': uri.host,
        'port': uri.port,
        'secret': peer.secret,
        'version': ref.read(syncAppVersionProvider),
        'syncVersion': instanceSyncProtocolVersion,
        ...?fields,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<SyncPreview> preview(SyncPeer peer) async {
    final reply = await _request(peer, 'preview');
    final status = SyncSnapshotResult.fromReply(reply?['code']);
    final version = reply?['version'];
    final protocol = reply?['syncVersion'];
    if (status != SyncSnapshotResult.applied) {
      return (
        result: (status: status, version: version, protocol: protocol),
        meter: null,
      );
    }
    final meter = _decodeMeter(reply?['meter']);
    return (
      result: (
        status: meter == null ? SyncSnapshotResult.quotaUnavailable : status,
        version: version,
        protocol: protocol,
      ),
      meter: meter,
    );
  }

  SyncMeter? _decodeMeter(String? raw) {
    if (raw == null) return null;
    try {
      final data = jsonDecode(raw);
      return switch (data) {
        {'used': final int used, 'limit': final int limit}
            when used >= 0 && limit >= 0 =>
          (used: used, limit: limit, editable: data['editable'] == true),
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  Future<SyncPeerResult> changeQuota(
    SyncPeer peer,
    SyncQuotaChange change, {
    int? warning,
  }) async {
    final reply = await _request(peer, 'changeQuota', {
      'options': jsonEncode({'limit': change.limit, 'reset': change.reset}),
    });
    final status = SyncSnapshotResult.fromReply(reply?['code']);
    if (ref.mounted) {
      ref.invalidate(syncReadingProvider(peer));
      if (status == SyncSnapshotResult.applied && warning != null) {
        await saveWarning(peer, warning);
      }
    }
    return (
      status: status,
      version: reply?['version'],
      protocol: reply?['syncVersion'],
    );
  }

  Future<void> push(
    List<SyncPeer> peers,
    void Function(SyncPeer, SyncPeerResult) onResult,
  ) async {
    if (safeModeBuild || peers.isEmpty) return;
    final pool = TaskPool(3);
    await ref.read(backupActionProvider.notifier).sendSnapshot((path) async {
      await Future.wait(
        peers.map(
          (peer) => pool.run(() async {
            final reply = await _request(peer, 'push', {
              'path': path,
              'options': jsonEncode({'limit': null, 'reset': false}),
            });
            onResult(peer, (
              status: SyncSnapshotResult.fromReply(reply?['code']),
              version: reply?['version'],
              protocol: reply?['syncVersion'],
            ));
          }),
        ),
      );
      return true;
    });
  }
}

@Riverpod(keepAlive: true)
TaskPool syncReadPool(Ref ref) => TaskPool(3);

@Riverpod(retry: _noRetry)
Future<SyncPreview> syncReading(Ref ref, SyncPeer peer) async {
  final pool = ref.watch(syncReadPoolProvider);
  final reading = await pool.run<SyncPreview>(() async {
    if (!ref.mounted || safeModeBuild) {
      return (
        result: (
          status: SyncSnapshotResult.noReply,
          version: null,
          protocol: null,
        ),
        meter: null,
      );
    }
    return ref.read(instanceSyncProvider.notifier).preview(peer);
  });
  if (ref.mounted &&
      reading.result.status != SyncSnapshotResult.versionMismatch) {
    final timer = Timer(const Duration(minutes: 1), ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return reading;
}

@riverpod
int syncWarningCount(Ref ref) {
  if (safeModeBuild) return 0;
  final settings = ref.watch(instanceSyncProvider).value;
  var count =
      ref.watch(usageMeterProvider.select((s) => s.value?.warned == true))
      ? 1
      : 0;
  if (settings == null) return count;
  for (final peer in settings.peers) {
    final warning = settings.warnings[peer.address] ?? 0;
    if (ref.watch(
      syncReadingProvider(peer).select((s) {
        final used = s.value?.meter?.used;
        return used != null && warning > 0 && used >= warning;
      }),
    )) {
      count++;
    }
  }
  return count;
}
