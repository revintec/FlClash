import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/usage_track.dart';
import 'package:flutter/widgets.dart';

class UsageMeterRow extends StatelessWidget {
  const UsageMeterRow({
    super.key,
    required this.used,
    required this.warning,
    required this.limit,
    required this.usedLabel,
    required this.usedHint,
    required this.onReset,
    required this.onEdit,
    this.showTrack = true,
  });

  final int? used, warning, limit;
  final String usedLabel, usedHint;
  final VoidCallback? onReset, onEdit;
  final bool showTrack;

  static const _horizontalPadding = 10.0;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final colors = context.colorScheme;
    final limited = (limit ?? 0) > 0 && (used ?? 0) >= limit!;
    final warned = (warning ?? 0) > 0 && (used ?? 0) >= warning!;
    final usedColor = switch ((limited, warned && !showTrack)) {
      (true, _) => colors.error,
      (false, true) =>
        colors.brightness == Brightness.dark
            ? const Color(0xFFFFD60A)
            : const Color(0xFF826800),
      _ => onReset == null ? colors.onSurfaceVariant : colors.primary,
    };
    final label = AppTextStyle.caption1
        .of(context)
        .copyWith(color: colors.onSurfaceVariant);
    final value = AppTextStyle.subheadline
        .of(context, emphasized: true)
        .copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    Widget amount(
      String title,
      String text, {
      Color? color,
      String? semanticsLabel,
      bool alignEnd = false,
    }) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(title, semanticsLabel: semanticsLabel, style: label),
        Text(text, style: value.copyWith(color: color ?? colors.onSurface)),
      ],
    );
    final usedButton = Tooltip(
      message: usedHint,
      child: PressSurface(
        fill: Colors.transparent,
        shape: AppShape.sm,
        padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
        minimum: const BoxConstraints(minHeight: 40),
        onPressed: onReset,
        child: amount(
          usedLabel,
          used?.traffic.show ?? '—',
          color: used == null ? colors.onSurfaceVariant : usedColor,
        ),
      ),
    );
    final thresholds = Tooltip(
      message: l.usageThresholds,
      child: PressSurface(
        fill: Colors.transparent,
        shape: AppShape.md,
        padding: const EdgeInsets.symmetric(
          horizontal: _horizontalPadding,
          vertical: 4,
        ),
        onPressed: onEdit,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [
            amount(
              l.syncWarnAt,
              warning == null
                  ? '—'
                  : warning == 0
                  ? l.disabled
                  : warning!.traffic.show,
              semanticsLabel: warned ? l.usageWarningReached : null,
            ),
            amount(
              showTrack && limited ? l.usageLimitReached : l.syncLimit,
              limit == null
                  ? '—'
                  : limit == 0
                  ? l.usageUnlimited
                  : limit!.traffic.show,
              color: limited ? colors.error : null,
              alignEnd: true,
            ),
          ],
        ),
      ),
    );
    if (!showTrack) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerEnd,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 10,
          children: [usedButton, thresholds],
        ),
      );
    }
    final track = UsageTrack(
      used: used,
      warning: warning ?? 0,
      limit: limit ?? 0,
    );
    return LayoutBuilder(
      builder: (context, box) {
        final compact =
            box.maxWidth < 320 * MediaQuery.textScalerOf(context).scale(1);
        final reading = [usedButton, Expanded(child: track)];
        return compact
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Row(spacing: 10, children: reading),
                  FittedBox(fit: BoxFit.scaleDown, child: thresholds),
                ],
              )
            : Row(
                spacing: 12,
                children: [
                  ...reading,
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: box.maxWidth * 0.5),
                    child: FittedBox(fit: BoxFit.scaleDown, child: thresholds),
                  ),
                ],
              );
      },
    );
  }
}
