import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';

class UsageTrack extends StatelessWidget {
  const UsageTrack({
    super.key,
    required this.used,
    required this.limit,
    required this.warning,
  });
  final int? used;
  final int limit, warning;
  static const _height = 40.0, _thickness = 8.0, _glyphSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final value = used;
    final scale = limit > 0 ? limit : warning;
    final fraction = value != null && scale > 0
        ? (value / scale).clamp(0.0, 1.0)
        : 0.0;
    final marker = value != null && warning > 0
        ? (warning / scale).clamp(0.0, 1.0)
        : null;
    final color = value != null && limit > 0 && value >= limit
        ? colors.destructive
        : value != null && warning > 0 && value >= warning
        ? (colors.brightness == Brightness.dark
              ? const Color(0xFFFFD60A)
              : const Color(0xFFFFCC00))
        : colors.primary;
    return SizedBox(
      width: double.infinity,
      height: _height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: _glyphSize / 2),
            child: SizedBox(
              width: double.infinity,
              height: _thickness,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  shape: AppShape.full,
                  color: SurfaceLevel.inset.colorOf(colors),
                ),
                child: FractionallySizedBox(
                  widthFactor: fraction,
                  alignment: AlignmentDirectional.centerStart,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      shape: AppShape.full,
                      color: color,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (marker case final position?)
            Positioned(
              left: 0,
              right: 0,
              // The caret tip sits at y=16 in the glyph's 24-unit view box.
              top: (_height - _thickness) / 2 - _glyphSize * 16 / 24,
              child: Align(
                alignment: AlignmentDirectional(2 * position - 1, 0),
                child: GlyphIcon(
                  AppGlyphs.caretDown,
                  size: _glyphSize,
                  fill: 1,
                  color: colors.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
