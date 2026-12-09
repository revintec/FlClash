import 'package:fl_clash/common/app_ports.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/pages/home.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/views/about.dart';
import 'package:fl_clash/views/macos_app_menu.dart';
import 'package:fl_clash/views/tools.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../helpers/test_app.dart';

class _Window extends Mock implements WindowPort {}

void main() {
  for (final width in [1200.0, 500.0]) {
    testWidgets('About menu opens the Tools page only once at width $width', (
      tester,
    ) async {
      final size = Size(width, 1000);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final previousWindow = windowPort;
      final window = _Window();
      when(window.show).thenAnswer((_) async {});
      windowPort = window;
      addTearDown(() => windowPort = previousWindow);
      globalState.packageInfo = PackageInfo(
        appName: 'FlClash',
        packageName: 'com.follow.clash',
        version: '0.9.8',
        buildNumber: '1',
      );
      final container = ProviderContainer(
        overrides: [
          navigationItemsStateProvider.overrideWithValue(
            NavigationItemsState(
              value: [
                NavigationItem(
                  glyph: AppGlyphs.dashboard,
                  label: PageLabel.dashboard,
                  builder: (_) => const SizedBox(),
                ),
                NavigationItem(
                  glyph: AppGlyphs.tools,
                  label: PageLabel.tools,
                  builder: (_) => const ToolsView(),
                ),
              ],
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      globalState.container = container;
      container.read(viewSizeProvider.notifier).value = size;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const TestApp(
            locale: Locale('en'),
            child: MacosAppMenu(child: HomePage()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> aboutMenu() async {
        const codec = StandardMethodCodec();
        final reply = await tester.binding.defaultBinaryMessenger
            .handlePlatformMessage(
              'flclash/app-menu',
              codec.encodeMethodCall(const MethodCall('showAbout')),
              null,
            );
        expect(codec.decodeEnvelope(reply!), isNull);
      }

      await aboutMenu();
      await aboutMenu();
      await tester.pumpAndSettle();
      expect(container.read(currentPageLabelProvider), PageLabel.tools);
      final about = find.byType(AboutView);
      expect(about, findsOneWidget);
      final navigator = Navigator.of(tester.element(about));
      expect(
        navigator,
        width > 600
            ? isNot(globalState.navigatorKey.currentState)
            : globalState.navigatorKey.currentState,
      );
      navigator.pop();
      await tester.pumpAndSettle();
      expect(about, findsNothing);

      final row = find.text('About');
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
      final original = tester.element(about);
      await aboutMenu();
      await tester.pumpAndSettle();
      expect(tester.element(about), same(original));
      navigator.pop();
      await tester.pumpAndSettle();
      expect(about, findsNothing);
      verify(window.show).called(3);
    });
  }
}
