import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/state.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/usage_limit_dialog.dart';
import 'package:fl_clash/widgets/usage_meter_row.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UsageQuota extends ConsumerWidget {
  const UsageQuota({super.key, this.showTrack = false});
  final bool showTrack;

  Future<void> _edit(
    BuildContext context,
    WidgetRef ref,
    LocalUsageMeter meter,
  ) async {
    final importer = ref.read(usageImporterProvider);
    final next = await showFormSheet<UsageThresholdsValue>(
      context: context,
      builder: (_) =>
          UsageThresholdsForm(warning: meter.warning, limit: meter.limit),
    );
    if (next == null ||
        (next.warning == meter.warning && next.limit == meter.limit)) {
      return;
    }
    await globalState.safeRun(
      () => importer.changeQuota(
        limit: next.limit == meter.limit ? null : next.limit,
        warning: next.warning == meter.warning ? null : next.warning,
      ),
    );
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
    return UsageMeterRow(
      used: meter?.used,
      warning: meter?.warning,
      limit: meter?.limit,
      usedLabel: showTrack ? l.localUsage : l.syncUsed,
      usedHint: meter?.limited == true ? l.usageBlocked : l.usageProxy,
      onReset: meter == null ? null : () => _reset(context, ref),
      onEdit: meter == null ? null : () => _edit(context, ref, meter),
      showTrack: showTrack,
    );
  }
}
