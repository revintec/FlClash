import 'dart:async';

import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/views/dashboard/widgets/usage_quota.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/test_app.dart';

class _Importer extends Mock implements UsageImporter {}

void main() {
  testWidgets('raising the limit or confirming reset clears the cutoff', (
    tester,
  ) async {
    final importer = _Importer();
    final updates = StreamController<({int used, int limit})>();
    addTearDown(updates.close);
    when(() => importer.changeQuota(limit: 3 << 29)).thenAnswer((_) async {
      updates.add((used: 256, limit: 3 << 29));
    });
    when(() => importer.changeQuota(reset: true)).thenAnswer((_) async {
      updates.add((used: 0, limit: 256));
    });
    await tester.pumpWidget(
      TestApp(
        locale: const Locale('en'),
        overrides: [
          usageImporterProvider.overrideWithValue(importer),
          usageMeterProvider.overrideWith((_) => updates.stream),
        ],
        child: const Center(child: SizedBox(width: 200, child: UsageQuota())),
      ),
    );
    const paused = 'Traffic paused. Reset usage or raise the limit to resume.';
    updates.add((used: 256, limit: 256));
    await tester.pumpAndSettle();
    expect(find.byTooltip(paused), findsOneWidget);
    await tester.tap(find.byTooltip('Usage limit'));
    await tester.pumpAndSettle();
    final input = find.byType(EditableText);
    final unit = find.text('GB');
    expect(
      tester.getTopLeft(unit).dx,
      greaterThanOrEqualTo(tester.getTopRight(input).dx),
    );
    await tester.enterText(input, '');
    await tester.pumpAndSettle();
    expect(find.text('0 = no limit'), findsOneWidget);
    expect(unit.hitTestable(), findsOneWidget);
    await tester.enterText(input, '1.5');
    await tester.pump();
    expect(unit.hitTestable(), findsOneWidget);
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    verify(() => importer.changeQuota(limit: 3 << 29)).called(1);
    expect(find.text('1.5GB'), findsOneWidget);
    expect(find.byTooltip(paused), findsNothing);
    updates.add((used: 256, limit: 256));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(paused));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    verifyNever(() => importer.changeQuota(reset: true));
    expect(find.byTooltip(paused), findsOneWidget);
    await tester.tap(find.byTooltip(paused));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    verify(() => importer.changeQuota(reset: true)).called(1);
    expect(find.text('0B'), findsOneWidget);
    expect(find.text('256B'), findsOneWidget);
    expect(find.byTooltip(paused), findsNothing);
  });
}
