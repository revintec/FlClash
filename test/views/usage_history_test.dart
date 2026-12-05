import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/database/usage_exchange.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/views/usage_history.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

const UsageLine saved = (
  app: 'Browser',
  host: 'example.net',
  source: '127.0.0.1',
  port: 443,
  network: 'tcp',
  outbound: 'Test node',
  rule: 'MATCH',
  profile: 'Work profile',
  failure: '',
  start: 1000,
  seen: 2000,
  up: 256,
  down: 2048,
  count: 1,
  closed: true,
  proxied: true,
  auxiliary: false,
);

const _peer = (address: 'office.test:7889', secret: 'unit-test-shared-secret');

class _Paired extends InstanceSync {
  @override
  Future<SyncSettings> build() async => const SyncSettings(peers: [_peer]);
}

void main() {
  testWidgets(
    'a saved destination can fail, retry, drill in and switch back to local history',
    (tester) async {
      const channel = MethodChannel('flclash/instance-sync');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var calls = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'queryUsage');
        final args = call.arguments as Map;
        expect(args['host'], 'office.test');
        expect(args['port'], 7889);
        expect(args['secret'], _peer.secret);
        final q = decodeUsageQuery(args['query'] as String);
        if (++calls == 1) return null;
        expect(q.process, q.byApp ? null : 'Browser');
        return encodeUsagePage([saved]);
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('en'),
          overrides: [
            instanceSyncProvider.overrideWith(_Paired.new),
            usageDestinationsProvider.overrideWith((_) => [_peer.address]),
            usageHistoryProvider(
              byApp: true,
              day: null,
              search: '',
              page: 0,
            ).overrideWith((_) => Stream.value([])),
          ],
          child: const UsageHistoryView(),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, 0);
      await tester.tap(find.text('This device'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_peer.address).last);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Couldn’t read usage history'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Browser'));
      await tester.pumpAndSettle();
      expect(find.text('example.net'), findsOneWidget);
      await tester.tap(find.text(_peer.address));
      await tester.pumpAndSettle();
      await tester.tap(find.text('This device').last);
      await tester.pumpAndSettle();
      expect(find.text('example.net'), findsNothing);
      expect(find.text('This device'), findsOneWidget);
      expect(calls, 3);
    },
  );

  testWidgets(
    'a saved app opens its connections and their recorded details without a core',
    (tester) async {
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('en'),
          overrides: [
            usageHistoryProvider(
              byApp: true,
              day: null,
              search: '',
              page: 0,
            ).overrideWith((_) => Stream.value([saved])),
            usageHistoryProvider(
              byApp: false,
              day: null,
              search: '',
              page: 0,
              process: 'Browser',
            ).overrideWith((_) => Stream.value([saved])),
          ],
          child: const UsageHistoryView(),
        ),
      );
      await tester.pumpAndSettle();
      void expectBothDirectionsVisible() {
        const amounts = '↑ 256B\n↓ 2KB';
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(amounts),
        );
        final download = paragraph.getBoxesForSelection(
          TextSelection(
            baseOffset: amounts.indexOf('↓'),
            extentOffset: amounts.length,
          ),
        );
        expect(download, isNotEmpty);
        expect(download.last.bottom, lessThanOrEqualTo(paragraph.size.height));
      }

      expectBothDirectionsVisible();
      await tester.tap(find.text('Browser'));
      await tester.pumpAndSettle();
      expect(find.text('example.net'), findsOneWidget);
      expectBothDirectionsVisible();
      await tester.tap(find.text('example.net'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Work profile', findRichText: true),
        findsWidgets,
      );
      expect(
        find.textContaining('Download: 2KB', findRichText: true),
        findsOneWidget,
      );
    },
  );
}
