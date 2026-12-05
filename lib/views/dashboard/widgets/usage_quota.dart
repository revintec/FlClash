import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/views/dashboard/style.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _gib = 1 << 30;

bool isUsageLimitReached(({int used, int limit})? meter) =>
    meter != null && meter.limit > 0 && meter.used >= meter.limit;

int? _parseLimit(String text) {
  final amount = double.tryParse(text.trim().replaceAll(',', '.'));
  if (amount == null || !amount.isFinite || amount < 0 || amount >= 1 << 33) {
    return null;
  }
  final bytes = (amount * _gib).round();
  return bytes == 0 && amount != 0 ? null : bytes;
}

class UsageQuota extends ConsumerWidget {
  const UsageQuota({super.key});

  Future<void> _edit(BuildContext context, WidgetRef ref, int bytes) async {
    final l = context.appLocalizations;
    final importer = ref.read(usageImporterProvider);
    final text = await dialogs.showCommonDialog<String>(
      context: context,
      child: InputDialog(
        title: l.usageLimit,
        hintText: l.usageLimitHint,
        suffixText: TrafficUnit.GB.name,
        value: (bytes / _gib).toString().replaceFirst(RegExp(r'\.0$'), ''),
        selectAll: true,
        maxLength: 24,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        validator: (v) =>
            _parseLimit(v ?? '') == null ? l.usageLimitInvalid : null,
      ),
    );
    if (text != null) {
      await globalState.safeRun(
        () => importer.changeQuota(limit: _parseLimit(text)!),
      );
    }
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final l = context.appLocalizations;
    final importer = ref.read(usageImporterProvider);
    final confirmed = await dialogs.showMessage(
      context: context,
      title: l.usageProxy,
      confirmText: l.reset,
      message: TextSpan(text: l.usageResetPrompt),
    );
    if (confirmed == true) {
      await globalState.safeRun(() => importer.changeQuota(reset: true));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final meter = ref.watch(usageMeterProvider).value;
    final used = meter?.used;
    final limit = meter?.limit;
    final reached = isUsageLimitReached(meter);
    final style = DashboardText.statusValue(context);
    Widget action(String value, String label, VoidCallback? press) => Tooltip(
      message: label,
      child: Semantics(
        label: label,
        button: true,
        child: PressSurface(
          onPressed: press,
          fill: Colors.transparent,
          shape: AppShape.all(AppCorner.sm),
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 3),
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style.copyWith(
              color: reached
                  ? context.colorScheme.error
                  : context.colorScheme.primary,
            ),
          ),
        ),
      ),
    );
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          action(
            used == null ? '—' : used.traffic.show,
            reached ? l.usageBlocked : l.usageProxy,
            meter == null ? null : () => _reset(context, ref),
          ),
          Text(
            '/',
            style: style.copyWith(
              color: reached
                  ? context.colorScheme.error
                  : context.colorScheme.onSurfaceVariant,
            ),
          ),
          action(
            limit == null
                ? '—'
                : limit == 0
                ? l.usageUnlimited
                : limit.traffic.show,
            l.usageLimit,
            meter == null ? null : () => _edit(context, ref, meter.limit),
          ),
        ],
      ),
    );
  }
}
