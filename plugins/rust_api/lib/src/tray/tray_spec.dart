import 'tray_menu.dart';

enum TrayIconPosition { leading, trailing }

final class TrayIcon {
  const TrayIcon.asset(
    this.asset, {
    this.isTemplate = false,
    this.size = 18,
    this.position = TrayIconPosition.leading,
    this.badge = 0,
  });

  final String asset;
  final bool isTemplate;
  final int size;
  final TrayIconPosition position;
  final int badge;
}

final class TraySpec {
  const TraySpec({required this.icon, this.toolTip = '', this.menu = const []});

  final TrayIcon icon;
  final String toolTip;
  final List<TrayMenuItem> menu;
}
