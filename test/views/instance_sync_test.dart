import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/providers/action.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/views/instance_sync.dart';
import 'package:fl_clash/widgets/usage_track.dart';
import 'package:flutter/services.dart';
import 'package:fl_clash/ui/ui.dart'
    show ActivityIndicator, AlertDialog, TonalButton;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

const _first = (
  address: 'first.test:$defaultSyncPort',
  secret: 'first-test-secret',
);
const _second = (address: '[fd00::2]:47821', secret: 'second-test-secret');

class _Snapshot extends BackupAction {
  bool fail = false;

  @override
  Future<bool> sendSnapshot(BackupDelivery deliver) async {
    if (fail) throw StateError('cannot create snapshot');
    return deliver('snapshot.zip');
  }
}

void main() {
  Future<ProviderContainer> openSync(
    WidgetTester tester, {
    SyncSettings initial = const SyncSettings(),
    Stream<LocalUsageMeter> local = const Stream.empty(),
    FutureOr<Map<String, String>?> Function(String host)? reply,
    FutureOr<Map<String, String>?> Function(String host)? preview,
    void Function(String host, Map options)? onPush,
    void Function(String host, Map options)? onEdit,
    FutureOr<String> quotaReply = 'OK',
  }) async {
    const channel = MethodChannel('flclash/instance-sync');
    final messenger = tester.binding.defaultBinaryMessenger;
    bool hasVersions(MethodCall call) => switch (call.arguments) {
      {'version': '1.2.3+10', 'syncVersion': instanceSyncProtocolVersion} =>
        true,
      _ => false,
    };
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => switch (call.method) {
        'load' => initial.encode(),
        'preview' when hasVersions(call) =>
          preview == null
              ? {
                  'code': 'OK',
                  'version': '1.2.3+10',
                  'meter': jsonEncode(
                    (call.arguments as Map)['host'] == 'first.test'
                        ? {'used': 2 << 30, 'limit': 10 << 30, 'editable': true}
                        : {'used': 3 << 30, 'limit': 0, 'editable': true},
                  ),
                }
              : await preview((call.arguments as Map)['host'] as String),
        'changeQuota' when hasVersions(call) => (() async {
          final args = call.arguments as Map;
          onEdit?.call(
            args['host'] as String,
            jsonDecode(args['options'] as String) as Map,
          );
          return {'code': await quotaReply, 'version': '1.2.3+10'};
        })(),
        'push' when hasVersions(call) => (() {
          final args = call.arguments as Map;
          onPush?.call(
            args['host'] as String,
            jsonDecode(args['options'] as String) as Map,
          );
          return reply?.call(args['host'] as String);
        })(),
        'configure'
            when call.arguments == null ||
                (call.arguments as Map).isEmpty ||
                hasVersions(call) =>
          null,
        'save' => null,
        _ => throw MissingPluginException(),
      },
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final container = ProviderContainer(
      overrides: [
        usageMeterProvider.overrideWith((_) => local),
        backupActionProvider.overrideWith(_Snapshot.new),
        syncAppVersionProvider.overrideWithValue('1.2.3+10'),
      ],
    );
    globalState.container = container;
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          includeNavigatorKey: true,
          child: InstanceSyncView(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets(
    'local usage stays first without remotes and a local warning clears after reset',
    (tester) async {
      final updates = StreamController<LocalUsageMeter>();
      addTearDown(() => unawaited(updates.close()));
      final scope = await openSync(tester, local: updates.stream);
      final badges = scope.listen(syncWarningCountProvider, (_, _) {});
      addTearDown(badges.close);
      updates.add((used: 80 << 30, warning: 80 << 30, limit: 100 << 30));
      await tester.pumpAndSettle();
      expect(badges.read(), 1);
      expect(
        tester.getCenter(find.text('Local usage')).dy,
        lessThan(tester.getCenter(find.text('Add a destination')).dy),
      );
      expect(find.text('Warning reached'), findsNothing);
      expect(
        tester.getCenter(find.byType(UsageTrack)).dy,
        closeTo(tester.getCenter(find.byTooltip('Proxy usage')).dy, 0.5),
      );
      updates.add((used: 0, warning: 80 << 30, limit: 100 << 30));
      await tester.pumpAndSettle();
      expect(badges.read(), 0);
    },
  );

  test('peer addresses require an explicit port and accept bracketed IPv6', () {
    expect(syncAddress(_second.address)?.host, 'fd00::2');
    for (final address in [
      'host',
      'host:0',
      'host:65536',
      'user@host:2',
      'host:2/path',
      'https://host:2',
    ]) {
      expect(syncAddress(address), isNull);
    }
  });

  testWidgets('a new receiver starts on 7889 and keeps a custom port', (
    tester,
  ) async {
    final container = await openSync(tester);
    await tester.tap(find.byTooltip('Sync settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Receive settings on utun4'));
    await tester.pumpAndSettle();
    final port = find.byType(EditableText).first;
    expect(tester.widget<EditableText>(port).controller.text, '7889');
    await tester.enterText(port, '17989');
    await tester.tap(find.byTooltip('Save'));
    await tester.pumpAndSettle();
    final receiver = container
        .read(instanceSyncProvider)
        .requireValue
        .receiver!;
    expect(receiver.enabled, isTrue);
    expect(receiver.port, 17989);
    await tester.tap(find.text('Receiver port and secret'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(port).controller.text, '17989');
  });

  testWidgets('the receiver names both builds in its version mismatch alert', (
    tester,
  ) async {
    await openSync(tester);
    const channel = MethodChannel('flclash/instance-sync');
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(
        const MethodCall('versionMismatch', {
          'version': '1.2.3+8',
          'syncVersion': '2.0',
        }),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.text('Instance sync failed'), findsOneWidget);
    expect(
      find.textContaining(
        'this Mac uses sync protocol 1.0; the other Mac uses 2.0',
        findRichText: true,
      ),
      findsWidgets,
    );
    expect(
      find.textContaining(
        'Sender: 1.2.3+8 · Receiver: 1.2.3+10',
        findRichText: true,
      ),
      findsWidgets,
    );
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
  });

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Finder dialogAction(String text) =>
      find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

  testWidgets(
    'usage controls target one receiver; reset requires confirmation and warning stays local',
    (tester) async {
      final writes = <Object>[];
      final c = await openSync(
        tester,
        initial: const SyncSettings(peers: [_first, _second]),
        onPush: (_, _) => fail('quota action sent settings'),
        onEdit: (host, opts) => writes.add([host, opts]),
      );
      final firstRow = find.byKey(ValueKey(_first.address));
      final secondRow = find.byKey(ValueKey(_second.address));
      Finder inRow(Finder row, Finder child) =>
          find.descendant(of: row, matching: child);
      final fields = find.byType(EditableText);
      await tester.tapAt(
        tester.getCenter(inRow(firstRow, find.byType(UsageTrack))),
      );
      await tester.pumpAndSettle();
      expect(fields, findsNothing);
      expect(writes, isEmpty);
      await tap(tester, find.text('2GB'));
      await tap(tester, dialogAction('Cancel'));
      expect(writes, isEmpty);
      await tap(tester, find.text('2GB'));
      await tap(tester, dialogAction('Reset Usage'));
      await tap(tester, inRow(secondRow, find.text('No limit')));
      expect(fields, findsNWidgets(2));
      expect(tester.widget<EditableText>(fields.last).controller.text, '0');
      await tester.enterText(fields.last, '2.5');
      await tap(tester, find.byTooltip('Save'));
      await tap(tester, inRow(firstRow, find.text('Warn at')));
      expect(fields, findsNWidgets(2));
      expect(tester.widget<EditableText>(fields.last).controller.text, '10');
      await tester.enterText(fields.first, '1.5');
      await tester.enterText(fields.last, '8');
      await tap(tester, find.byTooltip('Save'));
      expect(writes, [
        [
          'first.test',
          {'reset': true, 'limit': null},
        ],
        [
          'fd00::2',
          {'reset': false, 'limit': 5 << 29},
        ],
        [
          'first.test',
          {'reset': false, 'limit': 8 << 30},
        ],
      ]);
      final settings = c.read(instanceSyncProvider).requireValue;
      expect(SyncSettings.decode(settings.encode()).warnings, {
        _first.address: 3 << 29,
      });
      expect(c.read(syncWarningCountProvider), 1);
      expect(inRow(firstRow, find.text('1.5GB')), findsOneWidget);
      expect(inRow(secondRow, find.text('Disabled')), findsOneWidget);
      await tap(tester, inRow(firstRow, find.text('Limit')));
      expect(tester.widget<EditableText>(fields.first).controller.text, '1.5');
      await tester.enterText(fields.first, '');
      await tap(tester, find.byTooltip('Save'));
      expect(c.read(syncWarningCountProvider), 0);
      expect(writes, hasLength(3));
    },
  );

  testWidgets(
    'both thresholds finish saving if the user leaves before the reply',
    (tester) async {
      final ack = Completer<String>();
      final container = await openSync(
        tester,
        initial: const SyncSettings(peers: [_first]),
        quotaReply: ack.future,
      );
      await tap(tester, find.text('10GB'));
      final fields = find.byType(EditableText);
      await tester.enterText(fields.first, '5');
      await tester.enterText(fields.last, '12');
      await tap(tester, find.byTooltip('Save'));
      await tester.pumpWidget(const SizedBox());
      expect(
        container.read(instanceSyncProvider).requireValue.warnings,
        isEmpty,
      );
      ack.complete('OK');
      await tester.pumpAndSettle();
      expect(container.read(instanceSyncProvider).requireValue.warnings, {
        _first.address: 5 << 30,
      });
    },
  );

  testWidgets('a refused limit edit leaves the warning unchanged', (
    tester,
  ) async {
    final writes = <Object>[];
    final scope = await openSync(
      tester,
      initial: const SyncSettings(
        peers: [_first],
        warnings: {'first.test:7889': 1 << 30},
      ),
      onEdit: (_, opts) => writes.add(opts),
      quotaReply: 'ERR',
    );
    await tap(tester, find.text('1GB'));
    final fields = find.byType(EditableText);
    await tester.enterText(fields.first, '2');
    await tester.enterText(fields.last, '9');
    await tap(tester, find.byTooltip('Save'));
    expect(find.text('Instance sync failed'), findsOneWidget);
    expect(writes, [
      {'reset': false, 'limit': 9 << 30},
    ]);
    expect(
      scope.read(instanceSyncProvider).requireValue.warnings[_first.address],
      1 << 30,
    );
    await tap(tester, dialogAction('Confirm'));
  });

  testWidgets('unavailable and read-only receivers allow only warning edits', (
    tester,
  ) async {
    final scope = await openSync(
      tester,
      initial: const SyncSettings(peers: [_first, _second]),
      preview: (host) => host == 'first.test'
          ? {'code': 'OK', 'meter': '{"used":0,"limit":0}'}
          : null,
      onEdit: (_, _) => fail('read-only receiver received a quota edit'),
    );
    for (final peer in [_first, _second]) {
      final row = find.byKey(ValueKey(peer.address));
      await tap(
        tester,
        find.descendant(of: row, matching: find.text('Warn at')),
      );
      final input = find.byType(EditableText);
      expect(input, findsOneWidget);
      await tester.enterText(input, '3');
      await tap(tester, find.byTooltip('Save'));
      expect(
        scope.read(instanceSyncProvider).requireValue.warnings[peer.address],
        3 << 30,
      );
    }
  });

  testWidgets(
    'single and bulk send do not query quotas and never include quota changes',
    (tester) async {
      final writes = <String>[];
      var reads = 0;
      await openSync(
        tester,
        initial: const SyncSettings(peers: [_first, _second]),
        preview: (host) {
          reads++;
          if (host != 'first.test') return null;
          return {
            'code': 'OK',
            'version': 'previous',
            'meter': '{"used":0,"limit":0}',
          };
        },
        onPush: (host, opts) {
          expect(opts, {'reset': false, 'limit': null});
          writes.add(host);
        },
        reply: (host) => host == 'first.test'
            ? {'code': 'OK', 'version': 'previous'}
            : {'code': 'LB', 'version': 'receiver'},
      );
      expect(
        find.textContaining('doesn’t support separate quota edits'),
        findsOneWidget,
      );
      final initialReads = reads;
      await tap(tester, find.text('Send').first);
      await tap(tester, dialogAction('Cancel'));
      expect(writes, isEmpty);
      await tap(tester, find.text('Send').first);
      await tap(tester, dialogAction('Send'));
      expect(writes, ['first.test']);
      await tap(tester, find.text('Send to all…'));
      await tap(tester, dialogAction('Send'));
      expect(writes, ['first.test', 'first.test', 'fd00::2']);
      expect(reads, initialReads);
      expect(
        find.textContaining('must be enabled', findRichText: true),
        findsWidgets,
      );
      expect(
        find.textContaining('Receiver: receiver', findRichText: true),
        findsWidgets,
      );
      await tap(tester, dialogAction('Confirm'));
    },
  );

  testWidgets(
    'only the target shows progress; its acknowledgment expires and a failed send can be retried',
    (tester) async {
      final ack = Completer<Map<String, String>>();
      final scope = await openSync(
        tester,
        initial: const SyncSettings(peers: [_first, _second]),
        reply: (_) => ack.future,
      );
      await tap(tester, find.text('Send').first);
      await tester.tap(dialogAction('Send'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(ActivityIndicator), findsOneWidget);
      expect(find.text('Send'), findsOneWidget);
      ack.complete({'code': 'OK', 'version': 'receiver'});
      await tester.pumpAndSettle();
      Finder acknowledged() => find.byWidgetPredicate(
        (w) => w is TonalButton && w.label == 'Send' && w.glyph != null,
      );
      expect(acknowledged(), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      expect(acknowledged(), findsNothing);
      final snapshot = scope.read(backupActionProvider.notifier) as _Snapshot;
      snapshot.fail = true;
      await tap(tester, find.text('Send').first);
      await tap(tester, dialogAction('Send'));
      expect(find.text('Instance sync failed'), findsOneWidget);
      await tap(tester, dialogAction('Confirm'));
      expect(find.byType(ActivityIndicator), findsNothing);
      await tap(tester, find.text('Send').first);
      await tap(tester, dialogAction('Cancel'));
    },
  );

  testWidgets(
    'the background count updates at the absolute threshold without a mounted sync page',
    (tester) async {
      var used = 0;
      var available = true;
      var reads = 0;
      final local = StreamController<LocalUsageMeter>();
      addTearDown(() => unawaited(local.close()));
      final scope = await openSync(
        tester,
        local: local.stream,
        initial: const SyncSettings(
          peers: [_first],
          warnings: {'first.test:7889': 30},
        ),
        preview: (_) {
          reads++;
          return available
              ? {
                  'code': 'OK',
                  'meter': jsonEncode({'used': used, 'limit': 0}),
                }
              : null;
        },
      );
      final listener = scope.listen(syncWarningCountProvider, (_, _) {});
      addTearDown(listener.close);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      expect(listener.read(), 0);
      final before = reads;
      used = 30;
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(reads, before + 1);
      expect(listener.read(), 1);
      local.add((used: 10, warning: 10, limit: 20));
      await tester.pump();
      expect(listener.read(), 2);
      available = false;
      await tester.pump(const Duration(minutes: 1));
      await tester.pump();
      expect(listener.read(), 1);
      local.add((used: 0, warning: 10, limit: 20));
      await tester.pump();
      expect(listener.read(), 0);
      await scope
          .read(instanceSyncProvider.notifier)
          .save(const SyncSettings());
      await tester.pump();
      final removed = reads;
      await tester.pump(const Duration(minutes: 2));
      expect(reads, removed);
    },
  );
}
