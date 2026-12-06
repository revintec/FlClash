import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';

const _gib = 1 << 30;

int? parseUsageAmount(String text) {
  final amount = double.tryParse(text.trim().replaceAll(',', '.'));
  if (amount == null || !amount.isFinite || amount < 0 || amount >= 1 << 33) {
    return null;
  }
  final bytes = (amount * _gib).round();
  return bytes == 0 && amount != 0 ? null : bytes;
}

String formatUsageAmount(int? bytes) => bytes == null || bytes == 0
    ? ''
    : (bytes / _gib).toString().replaceFirst(RegExp(r'\.0$'), '');

Future<int?> showUsageLimitDialog(BuildContext context, int bytes) async {
  final l = context.appLocalizations;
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
          parseUsageAmount(v ?? '') == null ? l.usageLimitInvalid : null,
    ),
  );
  return text == null ? null : parseUsageAmount(text);
}
