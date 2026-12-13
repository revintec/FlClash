import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/usage_meter_row.dart';
import 'package:fl_clash/widgets/usage_track.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app.dart';

void main() {
  Future<void> showBar(
    WidgetTester tester,
    SyncMeter? meter,
    int warning,
  ) async {
    await tester.pumpWidget(
      TestApp(
        child: Center(
          child: SizedBox(
            width: 370,
            child: UsageMeterRow(
              used: meter?.used,
              limit: meter?.limit,
              usedLabel: 'Used',
              usedHint: 'Reset Usage',
              warning: warning,
              onReset: null,
              onEdit: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final fraction = find.descendant(
    of: find.byType(UsageMeterRow),
    matching: find.byType(FractionallySizedBox),
  );
  final fill = find.descendant(
    of: fraction,
    matching: find.byType(DecoratedBox),
  );
  final marker = find.byWidgetPredicate(
    (w) => w is GlyphIcon && w.glyph == AppGlyphs.caretDown,
  );
  Color? fillColor(WidgetTester tester) =>
      (tester.widget<DecoratedBox>(fill).decoration as ShapeDecoration).color;

  testWidgets(
    'the marker meets the fill at warning; the limit takes precedence without moving the amounts',
    (tester) async {
      Future<void> read(int used, {int warning = 60}) =>
          showBar(tester, (used: used, limit: 100, editable: true), warning);
      await read(40);
      final colors = tester.element(fraction).colorScheme;
      final track = tester.getRect(fraction);
      final usedLabel = tester.getTopLeft(find.text('Used'));
      expect(fillColor(tester), colors.primary);
      expect(tester.getRect(fill).width, closeTo(track.width * .4, .01));
      expect(
        tester.getCenter(marker).dx,
        closeTo(track.left + track.width * .6, .01),
      );
      await read(60);
      expect(
        tester.getRect(fill).right,
        closeTo(tester.getCenter(marker).dx, .01),
      );
      expect(fillColor(tester), const Color(0xFFFFCC00));
      await read(100);
      expect(fillColor(tester), colors.destructive);
      expect(tester.getRect(fill), tester.getRect(fraction));
      await read(120, warning: 0);
      expect(fillColor(tester), colors.destructive);
      expect(tester.getRect(fill), tester.getRect(fraction));
      expect(marker, findsNothing);
      expect(tester.getTopLeft(find.text('Used')), usedLabel);
      expect(find.text('Limit reached'), findsOneWidget);
      expect(find.text('Reached'), findsNothing);
    },
  );

  testWidgets(
    'an unlimited remote can warn but never shows a limit error; an unknown scale stays empty',
    (tester) async {
      Future<void> read(int used, int warning) =>
          showBar(tester, (used: used, limit: 0, editable: true), warning);
      await read(10, 20);
      final track = tester.getRect(fraction);
      expect(tester.getCenter(marker).dx, closeTo(track.right, .01));
      expect(tester.getRect(fill).width, closeTo(track.width / 2, .01));
      expect(find.text('No limit'), findsOneWidget);
      expect(
        tester.getTopRight(find.text('Limit')).dx,
        closeTo(tester.getTopRight(find.text('No limit')).dx, .01),
      );
      await read(22, 20);
      expect(tester.getRect(fill), track);
      expect(fillColor(tester), const Color(0xFFFFCC00));
      await read(22, 0);
      expect(marker, findsNothing);
      expect(tester.getSize(fill).width, 0);
      await showBar(tester, null, 20);
      expect(find.text('—'), findsNWidgets(2));
      expect(marker, findsNothing);
      expect(tester.getSize(fill).width, 0);
      expect(
        find.ancestor(
          of: find.byType(UsageTrack),
          matching: find.byType(PressSurface),
        ),
        findsNothing,
      );
    },
  );
}
