import 'dart:convert';
import 'dart:math';

import 'package:fl_clash/common/constant.dart';
import 'package:fl_clash/common/system.dart';
import 'package:fl_clash/common/task_pool.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/database/usage_exchange.dart';
import 'package:fl_clash/providers/action.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:flutter/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'generated/instance_sync.g.dart';

const _channel = MethodChannel('flclash/instance-sync');
const defaultSyncPort = 7889;
typedef SyncPeer = ({String address, String secret});
typedef SyncReceiver = ({int port, String secret, bool enabled});

class SyncSettings {
  const SyncSettings({this.receiver, this.peers = const []});

  final SyncReceiver? receiver;
  final List<SyncPeer> peers;

  String encode() => jsonEncode({
    if (receiver case final r?)
      'receiver': {'port': r.port, 'secret': r.secret, 'enabled': r.enabled},
    'peers': [
      for (final p in peers) {'address': p.address, 'secret': p.secret},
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

@Riverpod(retry: _noRetry)
Future<List<UsageLine>> remoteUsageHistory(
  Ref ref,
  String address,
  UsagePageQuery query,
) async {
  final settings = await ref.watch(instanceSyncProvider.future);
  if (!ref.mounted) return const [];
  final peer = settings.peers.firstWhere((p) => p.address == address);
  final uri = syncAddress(peer.address);
  if (safeModeBuild || uri == null) {
    throw const FormatException('Invalid sync destination');
  }
  final page = await _channel.invokeMethod<String>('queryUsage', {
    'host': uri.host,
    'port': uri.port,
    'secret': peer.secret,
    'query': encodeUsageQuery(query),
  });
  if (page == null) throw StateError('Usage history unavailable');
  return decodeUsagePage(page);
}

@Riverpod(keepAlive: true, retry: _noRetry)
class InstanceSync extends _$InstanceSync {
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
          return ref
              .read(backupActionProvider.notifier)
              .receiveSnapshot(call.arguments as String);
        case 'readUsage':
          final q = decodeUsageQuery(call.arguments as String);
          final rows = await ref
              .read(usageDatabaseProvider)
              .history(
                byApp: q.byApp,
                day: q.day,
                search: q.search,
                page: q.page,
                process: q.process,
              )
              .first;
          return encodeUsagePage(rows);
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

  Future<void> pushAll(void Function(SyncPeer, bool) onResult) async {
    if (safeModeBuild) return;
    final peers = state.requireValue.peers;
    final pool = TaskPool(3);
    await ref.read(backupActionProvider.notifier).sendSnapshot((path) async {
      await Future.wait(
        peers.map(
          (peer) => pool.run(() async {
            final uri = syncAddress(peer.address);
            var acknowledged = false;
            try {
              if (uri != null) {
                acknowledged =
                    await _channel.invokeMethod<bool>('push', {
                      'host': uri.host,
                      'port': uri.port,
                      'secret': peer.secret,
                      'path': path,
                    }) ??
                    false;
              }
            } finally {
              onResult(peer, acknowledged);
            }
          }),
        ),
      );
      return true;
    });
  }
}
