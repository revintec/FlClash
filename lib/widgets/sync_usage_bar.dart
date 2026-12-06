import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';

class SyncUsageBar extends StatelessWidget {
  const SyncUsageBar({
    super.key,
    required this.meter,
    required this.warning,
    required this.onReset,
    required this.onEditWarning,
    required this.onEditLimit,
  });

  final SyncMeter? meter;
  final int warning;
  final VoidCallback? onReset, onEditWarning, onEditLimit;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final m = meter;
    final limit = m?.limit ?? 0;
    final scale = limit > 0 ? limit : warning;
    final fraction = m != null && scale > 0
        ? (m.used / scale).clamp(0.0, 1.0)
        : 0.0;
    final warned = m != null && warning > 0 && m.used >= warning;
    final limited = m != null && limit > 0 && m.used >= limit;
    final colors = context.colorScheme;
    final color = limited
        ? colors.destructive
        : warned
        ? (colors.brightness == Brightness.dark
              ? const Color(0xFFFFD60A)
              : const Color(0xFFFFCC00))
        : colors.primary;
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: _Amount(
            label: l.syncUsed,
            value: m?.used.traffic.show ?? '—',
            hint: l.syncResetUsage,
            onPressed: onReset,
          ),
        ),
        Expanded(
          flex: 9,
          child: Tooltip(
            message: l.syncWarningTitle,
            excludeFromSemantics: true,
            child: PressSurface(
              fill: Colors.transparent,
              shape: AppShape.sm,
              onPressed: onEditWarning,
              child: Semantics(
                label: l.syncWarningTitle,
                value: [
                  warning > 0 ? warning.traffic.show : l.disabled,
                  if (limited)
                    '${l.syncLimit}: ${l.syncReached}'
                  else if (warned)
                    l.syncReached,
                ].join(', '),
                child: _Track(
                  fraction: fraction,
                  marker: m != null && warning > 0
                      ? (warning / scale).clamp(0.0, 1.0)
                      : null,
                  color: color,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: _Amount(
            label: l.syncLimit,
            value: m == null
                ? '—'
                : limit == 0
                ? l.usageUnlimited
                : limit.traffic.show,
            hint: l.usageLimit,
            onPressed: onEditLimit,
            atEnd: true,
          ),
        ),
      ],
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount({
    required this.label,
    required this.value,
    required this.hint,
    required this.onPressed,
    this.atEnd = false,
  });

  final String label, value, hint;
  final VoidCallback? onPressed;
  final bool atEnd;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: atEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: context.listCaptionStyle),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: AppTextStyle.subheadline
                .of(context, emphasized: true)
                .copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: onPressed == null
                      ? context.colorScheme.onSurface
                      : context.colorScheme.primary,
                ),
          ),
        ),
      ],
    );
    return Align(
      alignment: atEnd
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Tooltip(
        message: hint,
        child: PressSurface(
          fill: Colors.transparent,
          shape: AppShape.sm,
          minimum: const BoxConstraints(minHeight: 40),
          onPressed: onPressed,
          child: content,
        ),
      ),
    );
  }
}

class _Track extends StatelessWidget {
  const _Track({
    required this.fraction,
    required this.marker,
    required this.color,
  });

  final double fraction;
  final double? marker;
  final Color color;

  static const _height = 40.0, _thickness = 8.0, _glyphSize = 18.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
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
