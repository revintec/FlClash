import 'dart:async';
import 'dart:convert';

import 'package:fl_clash/providers/action.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/instance_sync.dart';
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
    FutureOr<Map<String, String>?> Function(String host)? reply,
    FutureOr<Map<String, String>?> Function(String host)? preview,
    void Function(String host, Map options)? onPush,
    void Function(String host, Map options)? onEdit,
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
        'changeQuota' when hasVersions(call) => (() {
          final args = call.arguments as Map;
          onEdit?.call(
            args['host'] as String,
            jsonDecode(args['options'] as String) as Map,
          );
          return {'code': 'OK', 'version': '1.2.3+10'};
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
      expect(
        tester.getCenter(find.text('Used').first).dx,
        lessThan(
          tester.getCenter(find.bySemanticsLabel('Usage warning').first).dx,
        ),
      );
      expect(
        tester.getCenter(find.bySemanticsLabel('Usage warning').first).dx,
        lessThan(tester.getCenter(find.text('Limit').first).dx),
      );
      await tap(tester, find.text('2GB'));
      await tap(tester, dialogAction('Cancel'));
      expect(writes, isEmpty);
      await tap(tester, find.text('2GB'));
      await tap(tester, dialogAction('Reset Usage'));
      await tap(tester, find.text('No limit'));
      await tester.enterText(find.byType(EditableText), '2.5');
      await tap(tester, dialogAction('Save'));
      expect(writes, [
        [
          'first.test',
          {'reset': true, 'limit': null},
        ],
        [
          'fd00::2',
          {'reset': false, 'limit': 5 << 29},
        ],
      ]);
      await tap(tester, find.bySemanticsLabel('Usage warning').first);
      await tester.enterText(find.byType(EditableText), '1.5');
      await tap(tester, dialogAction('Save'));
      final settings = c.read(instanceSyncProvider).requireValue;
      expect(SyncSettings.decode(settings.encode()).warnings, {
        _first.address: 3 << 29,
      });
      expect(c.read(syncWarningCountProvider), 1);
      expect(writes, hasLength(2));
      expect(find.text('1.5GB'), findsNothing);
      expect(find.text('Warn at'), findsNothing);
      expect(find.text('Reached'), findsNothing);
      await tap(tester, find.bySemanticsLabel('Usage warning').first);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        '1.5',
      );
      await tester.enterText(find.byType(EditableText), '');
      await tap(tester, dialogAction('Save'));
      expect(c.read(syncWarningCountProvider), 0);
    },
  );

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
      final scope = await openSync(
        tester,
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
      available = false;
      await tester.pump(const Duration(minutes: 1));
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
