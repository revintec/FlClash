import 'dart:async';

import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/widgets/usage_quota.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/test_app.dart';

class _Importer extends Mock implements UsageImporter {}

void main() {
  testWidgets(
    'both thresholds open one form, save together, and survive a reset',
    (tester) async {
      final importer = _Importer();
      final updates = StreamController<LocalUsageMeter>();
      addTearDown(() => unawaited(updates.close()));
      const gb = 1 << 30;
      when(
        () => importer.changeQuota(limit: 120 * gb, warning: 90 * gb),
      ).thenAnswer((_) async {
        updates.add((used: 82 * gb, warning: 90 * gb, limit: 120 * gb));
      });
      when(() => importer.changeQuota(reset: true)).thenAnswer((_) async {
        updates.add((used: 0, warning: 90 * gb, limit: 120 * gb));
      });
      await tester.pumpWidget(
        TestApp(
          locale: const Locale('en'),
          overrides: [
            usageImporterProvider.overrideWithValue(importer),
            usageMeterProvider.overrideWith((_) => updates.stream),
          ],
          child: const Center(child: UsageQuota()),
        ),
      );
      updates.add((used: 82 * gb, warning: 80 * gb, limit: 100 * gb));
      await tester.pumpAndSettle();
      expect(find.text('Warn at'), findsOneWidget);
      expect(
        tester.getTopRight(find.text('Limit')).dx,
        closeTo(tester.getTopRight(find.text('100GB')).dx, .01),
      );
      expect(find.text('Warning reached'), findsNothing);
      expect(
        tester.widget<Text>(find.text('Warn at')).semanticsLabel,
        'Warning reached',
      );
      final fields = find.byType(EditableText);
      Future<void> open(String text) async {
        await tester.tap(find.text(text));
        await tester.pumpAndSettle();
        expect(fields, findsNWidgets(2));
        expect(tester.widget<EditableText>(fields.first).controller.text, '80');
        expect(tester.widget<EditableText>(fields.last).controller.text, '100');
      }

      await open('80GB');
      Navigator.of(tester.element(fields.first)).pop();
      await tester.pumpAndSettle();
      verifyZeroInteractions(importer);
      await open('100GB');
      await tester.enterText(fields.first, '-1');
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();
      expect(fields, findsNWidgets(2));
      verifyZeroInteractions(importer);
      await tester.enterText(fields.first, '90');
      await tester.enterText(fields.last, '120');
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();
      verify(
        () => importer.changeQuota(limit: 120 * gb, warning: 90 * gb),
      ).called(1);
      expect(tester.widget<Text>(find.text('Warn at')).semanticsLabel, isNull);
      await tester.tap(find.text('82GB'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      verifyNever(() => importer.changeQuota(reset: true));
      await tester.tap(find.text('82GB'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(find.text('0B'), findsOneWidget);
      expect(find.text('90GB'), findsOneWidget);
      expect(find.text('120GB'), findsOneWidget);
    },
  );
}
