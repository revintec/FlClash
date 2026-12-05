import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/instance_sync.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

const _first = (
  address: 'first.test:$defaultSyncPort',
  secret: 'first-test-secret',
);
const _second = (address: '[fd00::2]:47821', secret: 'second-test-secret');

class _Sync extends InstanceSync {
  _Sync(this.initial);

  final SyncSettings initial;
  bool fail = false;

  @override
  Future<SyncSettings> build() async => initial;

  @override
  Future<void> save(SyncSettings settings) async => state = AsyncData(settings);

  @override
  Future<void> pushAll(void Function(SyncPeer, bool) onResult) async {
    if (fail) throw StateError('cannot create snapshot');
    onResult(_first, true);
    onResult(_second, false);
  }
}

void main() {
  Future<ProviderContainer> openSync(
    WidgetTester tester, {
    SyncSettings initial = const SyncSettings(),
  }) async {
    final container = ProviderContainer(
      overrides: [instanceSyncProvider.overrideWith(() => _Sync(initial))],
    );
    globalState.container = container;
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const TestApp(
          child: SingleChildScrollView(child: InstanceSyncSection()),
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

  testWidgets(
    'only an acknowledged peer gets a check and a failed push can be retried',
    (tester) async {
      final container = await openSync(
        tester,
        initial: const SyncSettings(peers: [_first, _second]),
      );
      final sync = container.read(instanceSyncProvider.notifier) as _Sync;
      final button = find.text('Push settings to all');
      double opacity(String address) => tester
          .widget<AnimatedOpacity>(
            find
                .descendant(
                  of: find.byKey(ValueKey(address)),
                  matching: find.byType(AnimatedOpacity),
                )
                .first,
          )
          .opacity;
      sync.fail = true;
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(opacity(_first.address), 0);
      sync.fail = false;
      await tester.tap(button);
      await tester.pump();
      expect(opacity(_first.address), 1);
      expect(opacity(_second.address), 0);
      expect(find.text('No acknowledgement from this Mac'), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(opacity(_first.address), 0);
    },
  );
}
