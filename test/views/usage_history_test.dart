import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/database/usage_exchange.dart';
import 'package:fl_clash/database/usage_report.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/providers/usage_history.dart';
import 'package:fl_clash/views/usage_history.dart';
import 'package:fl_clash/views/usage_history/chart.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

const _peer = (address: 'office.test:7889', secret: 'unit-test-shared-secret');

class _Paired extends InstanceSync {
  @override
  Future<SyncSettings> build() async => const SyncSettings(peers: [_peer]);
}

Map<String, dynamic> _record(
  String app,
  String host,
  int tick,
  int up,
  int down,
) => {
  'id': '$app/$host',
  'app': app,
  'host': host,
  'source': '127.0.0.1',
  'port': 443,
  'network': 'tcp',
  'outbound': 'Test node',
  'rule': 'MATCH',
  'profile': 'Work profile',
  'start': tick * usageSliceMs,
  'at': tick * usageSliceMs,
  'up': up,
  'down': down,
  'closed': true,
  'proxied': true,
};

void main() {
  late UsageDatabase db;
  setUp(() async {
    db = UsageDatabase(NativeDatabase.memory());
    await db.store([
      _record('Browser', 'alpha.test', 1000, 256, 2048),
      _record('Reader', 'alpha.test', 1010, 10, 40),
      _record('Reader', 'zeta.test', 1019, 8192, 0),
    ]);
  });
  tearDown(() => db.close());

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      TestApp(
        locale: const Locale('en'),
        overrides: [
          usageDatabaseProvider.overrideWithValue(db),
          usageDestinationsProvider.overrideWith((_) => []),
        ],
        child: const UsageHistoryView(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Rect plot(WidgetTester tester) => tester.getRect(
    find.byWidgetPredicate(
      (w) =>
          w is Semantics && (w.properties.label ?? '').startsWith('Timeline:'),
    ),
  );

  Future<void> switchSource(WidgetTester tester, String from, String to) async {
    await tester.tap(find.text(from));
    await tester.pumpAndSettle();
    await tester.tap(find.text(to).last);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'app and domain overlays keep the total scale, full bar width and range denominator',
    (tester) async {
      await tester.runAsync(
        () => db.store([
          _record('Notes', 'other.test', 1000, 1024, 4096),
          _record('Browser', 'cdn.alpha.test', 1000, 320, 704),
        ]),
      );
      await open(tester);
      expect(find.text('19.9% · Connections: 2'), findsOneWidget);
      List<Rect> firstBar() {
        final paint = find.descendant(
          of: find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                (w.properties.label ?? '').startsWith('Timeline:'),
          ),
          matching: find.byType(CustomPaint),
        );
        final canvas = TestRecordingCanvas();
        tester
            .widget<CustomPaint>(paint)
            .painter!
            .paint(canvas, tester.getSize(paint));
        final rects = [
          for (final call in canvas.invocations)
            if (call.invocation.memberName == #drawRect)
              call.invocation.positionalArguments.first as Rect,
        ];
        return rects.where((rect) => rect.left == rects.first.left).toList();
      }

      final base = firstBar();
      expect(base, hasLength(2));
      await tester.tap(find.text('Browser'));
      await tester.pumpAndSettle();
      expect(find.text('Browser · 19.9%'), findsOneWidget);
      final layered = firstBar();
      expect(layered.take(2), base);
      expect(layered, hasLength(4));
      for (final rect in layered.skip(2)) {
        expect((rect.left, rect.right), (base.first.left, base.first.right));
      }
      expect(layered[2].height / base[0].height, closeTo(2752 / 6848, 0.001));
      expect(layered[3].height / base[1].height, closeTo(576 / 1600, 0.001));
      await tester.tapAt(plot(tester).centerLeft + const Offset(1, 0));
      await tester.pumpAndSettle();
      expect(find.text('27.3% · Connections: 1'), findsOneWidget);
      await tester.tap(find.text('alpha.test'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('alpha.test · 27.3%'), findsOneWidget);
      expect(find.byType(SelectionCheck), findsOneWidget);
      await tester.tap(find.text('Clear Selection'));
      await tester.pumpAndSettle();
      expect(find.text('alpha.test · 13.8%'), findsOneWidget);
      final domain = firstBar();
      expect(domain.take(2), base);
      expect(domain[2].height / base[0].height, closeTo(2048 / 6848, 0.001));
      await tester.tap(find.text('Browser'));
      await tester.pumpAndSettle();
      expect(find.text('All traffic'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'domains sort across apps; drill-down preserves both directions and makes the domain copyable',
    (tester) async {
      String? copied;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await open(tester);
      expect(find.text('Browser'), findsOneWidget);
      expect(find.text('alpha.test'), findsNothing);
      await tester.tap(find.text('Domain'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('zeta.test')).dy,
        lessThan(tester.getTopLeft(find.text('alpha.test')).dy),
      );
      await tester.tap(find.byTooltip('Sort'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Name'));
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(find.text('alpha.test')).dy,
        lessThan(tester.getTopLeft(find.text('zeta.test')).dy),
      );
      await tester.tap(find.text('App'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Browser'));
      await tester.pumpAndSettle();
      expect(find.text('alpha.test'), findsOneWidget);
      expect(find.text('zeta.test'), findsNothing);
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
      expect(download.last.bottom, lessThanOrEqualTo(paragraph.size.height));

      await tester.tap(find.text('alpha.test'));
      await tester.pumpAndSettle();
      final selection = find.byType(SelectionArea);
      expect(
        find.descendant(of: selection, matching: find.text('alpha.test')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: selection,
          matching: find.textContaining('Work profile'),
        ),
        findsOneWidget,
      );
      final region = tester.state<SelectableRegionState>(
        find.descendant(of: selection, matching: find.byType(SelectableRegion)),
      );
      region.selectAll();
      await tester.pump();
      region.contextMenuButtonItems
          .firstWhere((item) => item.type == ContextMenuButtonType.copy)
          .onPressed!();
      await tester.pump();
      expect(copied, contains('alpha.test'));
      expect(copied, contains('Work profile'));
      await tester.tap(find.byTooltip('Copy domain'));
      await tester.pumpAndSettle();
      expect(copied, 'alpha.test');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'direct drags replace the selection; horizontal scrolling pans the window',
    (tester) async {
      await open(tester);
      await tester.tap(find.text('Domain'));
      await tester.pumpAndSettle();
      UsageHistoryChart chart() =>
          tester.widget(find.byType(UsageHistoryChart));
      final original = chart().window;
      final rect = plot(tester);
      await tester.dragFrom(
        rect.centerLeft + Offset(rect.width * 0.05, 0),
        Offset(rect.width * 0.58, 0),
      );
      await tester.pumpAndSettle();
      expect(chart().selection, isNotNull);
      expect(find.text('alpha.test'), findsOneWidget);
      expect(find.text('zeta.test'), findsNothing);
      final first = chart().selection!;
      await tester.dragFrom(
        plot(tester).centerRight - Offset(rect.width * 0.01, 0),
        Offset(-rect.width * 0.22, 0),
        kind: PointerDeviceKind.mouse,
      );
      await tester.pumpAndSettle();
      expect(chart().selection!.start, greaterThanOrEqualTo(first.end));
      expect(chart().window, original);
      expect(find.text('zeta.test'), findsOneWidget);
      expect(find.text('alpha.test'), findsNothing);
      await tester.tap(find.text('Clear Selection'));
      await tester.pumpAndSettle();
      expect(find.text('zeta.test'), findsOneWidget);

      Future<void> zoomByWheel(double delta) async {
        tester.binding.handlePointerEvent(
          PointerScrollEvent(
            position: plot(tester).center,
            scrollDelta: Offset(0, delta),
          ),
        );
        await tester.pump(const Duration(milliseconds: 150));
        await tester.pumpAndSettle();
      }

      await zoomByWheel(-167);
      final zoom = chart().window;
      expect(zoom.length, lessThan(original.length));
      expect(find.text('zeta.test'), findsNothing);
      for (var i = 0; i < 12; i++) {
        tester.binding.handlePointerEvent(
          PointerScrollEvent(
            position: plot(tester).center,
            scrollDelta: Offset(rect.width * 0.04, 0),
          ),
        );
        await tester.pump(const Duration(milliseconds: 10));
      }
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(chart().window.start, greaterThan(zoom.start));
      expect(find.text('zeta.test'), findsOneWidget);
      await tester.tapAt(
        plot(tester).centerLeft + Offset(rect.width * 0.25, 0),
      );
      await tester.pumpAndSettle();
      expect(chart().selection!.length, 1);
      expect(find.textContaining(' · Duration: 5 minutes'), findsOneWidget);
      expect(find.text('No data'), findsOneWidget);
      final scrolled = chart().window;
      final trackpad = await tester.createGesture(
        kind: PointerDeviceKind.trackpad,
      );
      final center = plot(tester).center;
      await trackpad.panZoomStart(center);
      await trackpad.panZoomUpdate(center, pan: Offset(rect.width * 0.4, 0));
      await trackpad.panZoomEnd();
      await tester.pumpAndSettle();
      expect(chart().window.start, lessThan(scrolled.start));
      expect(chart().window.length, scrolled.length);
      expect(chart().selection, isNull);
      tester.binding.handlePointerEvent(
        PointerScrollEvent(
          position: plot(tester).center,
          scrollDelta: Offset(rect.width, 0),
        ),
      );
      await tester.pump(const Duration(milliseconds: 10));
      await tester.tapAt(plot(tester).centerRight - const Offset(1, 0));
      await tester.pumpAndSettle();
      expect(chart().window.end, original.end);
      expect(chart().selection, (start: original.end - 1, end: original.end));
      await zoomByWheel(167);
      expect(chart().window, original);
      final marker = find.descendant(
        of: find.byType(IgnorePointer),
        matching: find.text('8KB'),
      );
      expect(plot(tester).contains(tester.getCenter(marker)), isTrue);
      await tester.tapAt(tester.getCenter(marker));
      await tester.pumpAndSettle();
      expect(chart().selection!.start, original.start);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'resizing keeps a two-pixel bar gap and the selected range in the chart header',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 700);
      addTearDown(tester.view.reset);
      final start = DateTime(2026, 1, 5).millisecondsSinceEpoch ~/ usageSliceMs;
      final window = (start: start, end: start + 1152);
      final selected = (start: start + 287, end: start + 600);
      await tester.runAsync(
        () => db.store([
          for (var i = 0; i < window.length; i++)
            _record('Browser', 'density.test', start + i, i + 1, i + 1),
        ]),
      );
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('en'),
          overrides: [usageDatabaseProvider.overrideWithValue(db)],
          child: Align(
            child: UsageHistoryChart(
              source: null,
              app: null,
              search: '',
              bounds: window,
              window: window,
              selection: selected,
              onWindow: (_) {},
              onSelect: (_) {},
            ),
          ),
        ),
      );
      int checkPlot() {
        final timeline = find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              (w.properties.label ?? '').startsWith('Timeline:'),
        );
        final paint = find.descendant(
          of: timeline,
          matching: find.byType(CustomPaint),
        );
        final size = tester.getSize(paint);
        final canvas = TestRecordingCanvas();
        tester.widget<CustomPaint>(paint).painter!.paint(canvas, size);
        final bars = [
          for (final call in canvas.invocations)
            if (call.invocation.memberName == #drawRect)
              if (call.invocation.positionalArguments.first case final Rect r
                  when r.bottom == size.height && r.height < size.height)
                r,
        ]..sort((a, b) => a.left.compareTo(b.left));
        expect(bars.length, inInclusiveRange(size.width / 12, size.width / 6));
        for (var i = 1; i < bars.length; i++) {
          expect(bars[i].left - bars[i - 1].right, closeTo(2, 0.001));
        }
        expect(bars[bars.length ~/ 2].width, closeTo(8, 1));
        expect(
          tester.widget<Semantics>(timeline).properties.value,
          'Download: 313B, Upload: 313B',
        );
        final readout = find.text(
          '2026-01-05 23:55:00 – 2026-01-07 02:00:00 · Duration: 1 day 2 hours 5 minutes',
        );
        expect(
          tester.getBottomLeft(readout).dy,
          lessThan(tester.getTopLeft(timeline).dy),
        );
        final download = tester.getCenter(find.text('Download 313B'));
        final upload = tester.getCenter(find.text('Upload 313B'));
        expect(download.dy, closeTo(upload.dy, 1));
        expect(
          tester.getCenter(find.text('Clear Selection')).dy,
          closeTo(download.dy, 1),
        );
        if (size.width > 1000) {
          expect(tester.getCenter(readout).dy, closeTo(download.dy, 1));
        }
        return bars.length;
      }

      await tester.pumpAndSettle();
      final wide = checkPlot();
      tester.view.physicalSize = const Size(400, 700);
      await tester.pumpAndSettle();
      expect(checkPlot(), lessThan(wide / 2));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'a long list scrolls beneath the chart on a phone and shares the scroll in a short window',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 780);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(
        () => db.store([
          for (var i = 0; i < 30; i++)
            _record('Browser', 'host$i.test', 1000, i, i),
        ]),
      );
      await open(tester);
      await tester.tap(find.text('Domain'));
      await tester.pumpAndSettle();
      final initial = plot(tester).top;
      await tester.drag(find.text('alpha.test'), const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(plot(tester).top, initial);
      tester.view.physicalSize = const Size(390, 340);
      await tester.pumpAndSettle();
      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scrollable.position.jumpTo(250);
      await tester.pumpAndSettle();
      expect(find.textContaining('Download ').hitTestable(), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'a chart-capable older peer supplies range shares without claiming a domain overlay',
    (tester) async {
      const channel = MethodChannel('flclash/instance-sync');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        final query =
            jsonDecode((call.arguments as Map)['query'] as String) as Map;
        query.remove('capabilities');
        query.remove('count');
        expect(
          query['report'] == 'chart' && query.containsKey('domain'),
          isFalse,
        );
        return serveUsageQuery(db, jsonEncode(query));
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('en'),
          overrides: [
            instanceSyncProvider.overrideWith(_Paired.new),
            usageDestinationsProvider.overrideWith((_) => [_peer.address]),
            usageDatabaseProvider.overrideWithValue(db),
          ],
          child: const UsageHistoryView(),
        ),
      );
      await tester.pumpAndSettle();
      await switchSource(tester, 'This device', _peer.address);
      expect(find.text('21.8% · Connections: 1'), findsOneWidget);
      await tester.tap(find.text('Domain'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('alpha.test'));
      await tester.pumpAndSettle();
      expect(find.textContaining('highlight this domain'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('All traffic'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets('remote history ignores warning edits and serializes refreshes', (
    tester,
  ) async {
    const channel = MethodChannel('flclash/instance-sync');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final reports = <String>[];
    final sync = _Paired();
    var secret = _peer.secret;
    var active = 0;
    var peak = 0;
    Completer<void>? hold;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'save') return null;
      active++;
      if (active > peak) peak = active;
      try {
        final args = call.arguments as Map;
        expect(args['secret'], secret);
        final raw = args['query'] as String;
        reports.add((jsonDecode(raw) as Map)['report'] as String);
        if (hold case final gate?) await gate.future;
        return await serveUsageQuery(db, raw);
      } finally {
        active--;
      }
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      TestApp(
        locale: const Locale('en'),
        overrides: [
          usageDatabaseProvider.overrideWithValue(db),
          instanceSyncProvider.overrideWith(() => sync),
          usageDestinationsProvider.overrideWith((_) => [_peer.address]),
        ],
        child: const UsageHistoryView(),
      ),
    );
    await tester.pumpAndSettle();
    final refresh = find.widgetWithText(TonalButton, 'Refresh');
    final clear = find.widgetWithText(TonalButton, 'Clear Selection');
    expect(refresh, findsNothing);
    expect(clear, findsNothing);
    expect(find.byTooltip('Zoom in'), findsNothing);
    expect(find.byTooltip('Zoom out'), findsNothing);
    await switchSource(tester, 'This device', _peer.address);
    expect(refresh, findsOneWidget);
    expect(clear, findsNothing);
    await tester.tapAt(plot(tester).centerLeft + const Offset(1, 0));
    await tester.pumpAndSettle();
    final download = tester.getRect(find.textContaining('Download ').first);
    final clearRect = tester.getRect(clear);
    final refreshRect = tester.getRect(refresh);
    expect(clearRect.center.dy, closeTo(download.center.dy, 1));
    expect(refreshRect.center.dy, closeTo(download.center.dy, 1));
    expect(refreshRect.height, clearRect.height);
    expect(refreshRect.height, greaterThan(download.height));
    expect(clearRect.right, lessThan(refreshRect.left));
    expect(refreshRect.right, closeTo(plot(tester).right, 1));
    await tester.tap(clear);
    await tester.pumpAndSettle();
    expect(clear, findsNothing);
    await tester.runAsync(
      () => db.store([_record('New app', 'new.test', 1010, 2, 8)]),
    );
    reports.clear();
    await sync.save(
      const SyncSettings(peers: [_peer]).withWarning(_peer, 1024),
    );
    await tester.pumpAndSettle();
    expect(reports, isEmpty);
    await tester.pump(const Duration(minutes: 2));
    await tester.pumpAndSettle();
    expect(reports, isEmpty);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(minutes: 2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(minutes: 2));
    await tester.pumpAndSettle();
    expect(reports, isEmpty);
    expect(find.text('New app'), findsNothing);
    hold = Completer<void>();
    await tester.tap(refresh);
    await tester.pump();
    await tester.pump();
    expect(active, 1);
    await tester.pump(const Duration(minutes: 1));
    expect(reports, hasLength(1));
    hold.complete();
    hold = null;
    await tester.pumpAndSettle();
    expect(reports.where((report) => report == 'bounds'), hasLength(1));
    expect(reports.toSet(), {'bounds', 'chart', 'groups'});
    expect(find.text('New app'), findsOneWidget);
    expect(peak, 1);
    reports.clear();
    secret = 'replacement-test-secret';
    await sync.save(
      SyncSettings(peers: [(address: _peer.address, secret: secret)]),
    );
    await tester.pump();
    await tester.pumpAndSettle();
    expect(reports.toSet(), {'bounds', 'chart', 'groups'});
    await switchSource(tester, _peer.address, 'This device');
    reports.clear();
    await tester.pump(const Duration(minutes: 2));
    expect(reports, isEmpty);
    expect(refresh, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
  });

  testWidgets(
    'a paired Mac can fail, retry and serve the same chart and app drill-down',
    (tester) async {
      const channel = MethodChannel('flclash/instance-sync');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final queries = <Map>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'queryUsage');
        final args = call.arguments as Map;
        expect(args['host'], 'office.test');
        expect(args['secret'], _peer.secret);
        final raw = args['query'] as String;
        queries.add(jsonDecode(raw) as Map);
        if (queries.length == 1) return null;
        return serveUsageQuery(db, raw);
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await tester.pumpWidget(
        TestApp(
          locale: const Locale('en'),
          overrides: [
            instanceSyncProvider.overrideWith(_Paired.new),
            usageDestinationsProvider.overrideWith((_) => [_peer.address]),
            usageOverviewProvider(null).overrideWith(
              (_) => Stream.value((
                bounds: null,
                legacyApps: null,
                domainChart: true,
              )),
            ),
          ],
          child: const UsageHistoryView(),
        ),
      );
      await tester.pumpAndSettle();
      expect(queries, isEmpty);
      await switchSource(tester, 'This device', _peer.address);
      expect(
        find.textContaining('Couldn’t read usage history'),
        findsOneWidget,
      );
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('alpha.test'), findsNothing);
      await tester.tap(find.text('Browser'));
      await tester.pumpAndSettle();
      expect(
        queries.any((q) => q['report'] == 'chart' && q['app'] == 'Browser'),
        isTrue,
      );
      expect(find.text('zeta.test'), findsNothing);
      await tester.tap(find.text('alpha.test'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('alpha.test · 21.8%'), findsOneWidget);
      expect(
        queries.any(
          (q) =>
              q['report'] == 'chart' &&
              q['domain'] == 'alpha.test' &&
              q['app'] == 'Browser',
        ),
        isTrue,
      );
      final before = queries.where((q) => q['report'] == 'groups').length;
      final trackpad = await tester.createGesture(
        kind: PointerDeviceKind.trackpad,
      );
      final focus = plot(tester).center;
      await trackpad.panZoomStart(focus);
      for (var i = 1; i <= 10; i++) {
        await trackpad.panZoomUpdate(focus, scale: 1 + i / 10);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(queries.where((q) => q['report'] == 'groups').length, before);
      await trackpad.panZoomEnd();
      await tester.pumpAndSettle();
      final requests = queries.where((q) => q['report'] == 'groups');
      expect(requests.length, before + 1);
      expect(requests.last['end'] - requests.last['start'], 10);

      await switchSource(tester, _peer.address, 'This device');
      expect(find.text('alpha.test'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'scrolling app groups appends only requested batches and retries in place',
    (tester) async {
      await tester.runAsync(
        () => db.store([
          for (var i = 0; i < 2 * usagePageSize + 4; i++)
            _record('App $i', 'host$i.test', 1000, 1, 100000 - i),
        ]),
      );
      const channel = MethodChannel('flclash/instance-sync');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final pages = <int>[];
      var failNext = true;
      messenger.setMockMethodCallHandler(channel, (call) async {
        final raw = (call.arguments as Map)['query'] as String;
        final query = jsonDecode(raw) as Map;
        if (query['report'] == 'groups' && query['byApp'] == true) {
          final page = query['page'] as int;
          pages.add(page);
          if (page == 1 && failNext) {
            failNext = false;
            return null;
          }
        }
        return serveUsageQuery(db, raw);
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('en'),
          overrides: [
            usageDatabaseProvider.overrideWithValue(db),
            instanceSyncProvider.overrideWith(_Paired.new),
            usageDestinationsProvider.overrideWith((_) => [_peer.address]),
          ],
          child: const UsageHistoryView(),
        ),
      );
      await tester.pumpAndSettle();
      await switchSource(tester, 'This device', _peer.address);
      expect(pages, [0]);
      expect(find.text('App 0'), findsOneWidget);
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(pages, [0, 1]);
      expect(find.text('App 49'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      final offset = scroll.pixels;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(scroll.pixels, offset);
      expect(pages, [0, 1, 1]);
      expect(find.text('App 49'), findsOneWidget);
      expect(find.text('App 50'), findsOneWidget);
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.text('App 100'), findsOneWidget);
      scroll.jumpTo(scroll.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(pages, [0, 1, 1, 2]);
      await tester.tap(find.text('Domain'));
      await tester.pumpAndSettle();
      expect(find.text('host0.test'), findsOneWidget);
      expect(find.text('App 100'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );

  testWidgets(
    'an older paired Mac loads the next batch on scroll and keeps connection details selectable',
    (tester) async {
      const channel = MethodChannel('flclash/instance-sync');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final queries = <UsagePageQuery>[];
      var empty = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'queryUsage');
        final raw = (call.arguments as Map)['query'] as String;
        if (queries.isNotEmpty) {
          expect(jsonDecode(raw), isNot(contains('report')));
        }
        final q = decodeUsageQuery(raw);
        queries.add(q);
        if (empty) return '[]';
        return encodeUsagePage(
          await db
              .history(
                byApp: q.byApp,
                day: q.day,
                search: q.search,
                page: q.page,
                process: q.process,
              )
              .first,
        );
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.runAsync(
        () => db.store([
          for (var i = 0; i < usagePageSize; i++)
            _record('Browser', 'older$i.test', 900 + i, 1, 2),
        ]),
      );
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('en'),
          overrides: [
            usageDatabaseProvider.overrideWithValue(db),
            instanceSyncProvider.overrideWith(_Paired.new),
            usageDestinationsProvider.overrideWith((_) => [_peer.address]),
          ],
          child: const UsageHistoryView(),
        ),
      );
      await tester.pumpAndSettle();
      await switchSource(tester, 'This device', _peer.address);
      expect(queries, [initialUsagePage]);
      expect(
        find.textContaining('Update FlClash on the paired Mac'),
        findsOneWidget,
      );
      expect(find.byType(UsageHistoryChart), findsNothing);
      await tester.tap(find.text('Browser'));
      await tester.pumpAndSettle();
      expect((queries.last.process, queries.last.byApp), ('Browser', false));
      expect(queries.last.page, 0);
      await tester.scrollUntilVisible(find.text('older0.test'), 380);
      await tester.pumpAndSettle();
      expect(queries.last.page, 1);
      await tester.tap(find.text('older0.test'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(SelectionArea),
          matching: find.text('older0.test'),
        ),
        findsOneWidget,
      );
      expect(find.byTooltip('Copy domain'), findsOneWidget);
      expect(find.textContaining('Work profile'), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await switchSource(tester, _peer.address, 'This device');
      expect(find.byType(UsageHistoryChart), findsOneWidget);
      expect(
        find.textContaining('Update FlClash on the paired Mac'),
        findsNothing,
      );

      empty = true;
      queries.clear();
      await switchSource(tester, 'This device', _peer.address);
      expect(queries, [initialUsagePage]);
      expect(find.text('No data'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
      queries.clear();
      empty = false;
      await tester.tap(find.widgetWithText(TonalButton, 'Refresh'));
      await tester.pumpAndSettle();
      expect(queries, [initialUsagePage]);
      expect(find.text('Browser'), findsOneWidget);
      await tester.tap(find.text('All dates'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText), '2025-06-21');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(queries.last.day, DateTime(2025, 6, 21));
      expect(find.text('2025-06-21'), findsOneWidget);
      expect(find.byType(UsageHistoryChart), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
    },
  );
}
