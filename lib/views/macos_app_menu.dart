import 'package:fl_clash/common/app_ports.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MacosAppMenu extends ConsumerStatefulWidget {
  const MacosAppMenu({super.key, required this.child});

  final Widget child;

  static ValueNotifier<bool>? aboutRequestOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AboutRequest>()?.notifier;

  @override
  ConsumerState<MacosAppMenu> createState() => _MacosAppMenuState();
}

class _MacosAppMenuState extends ConsumerState<MacosAppMenu> {
  static const _channel = MethodChannel('flclash/app-menu');
  final _about = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'showAbout') throw MissingPluginException();
      await windowPort?.show();
      if (!mounted) return;
      ref.read(currentPageLabelProvider.notifier).toPage(PageLabel.tools);
      _about.value = true;
    });
  }

  @override
  Widget build(BuildContext context) =>
      _AboutRequest(notifier: _about, child: widget.child);

  @override
  void dispose() {
    _channel.setMethodCallHandler(null);
    _about.dispose();
    super.dispose();
  }
}

class _AboutRequest extends InheritedNotifier<ValueNotifier<bool>> {
  const _AboutRequest({required super.notifier, required super.child});
}
