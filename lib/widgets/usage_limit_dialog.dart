import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart' show TextInputAction;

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

typedef UsageThresholdsValue = ({int warning, int? limit});

class UsageThresholdsForm extends StatefulWidget {
  const UsageThresholdsForm({
    super.key,
    required this.warning,
    required this.limit,
    this.limitEditable = true,
    this.peerAddress,
  }) : assert(!limitEditable || limit != null);

  final int warning;
  final int? limit;
  final bool limitEditable;
  final String? peerAddress;

  @override
  State<UsageThresholdsForm> createState() => _UsageThresholdsFormState();
}

class _UsageThresholdsFormState extends State<UsageThresholdsForm> {
  late final _warning = TextEditingController(
    text: formatUsageAmount(widget.warning),
  );
  late final _limit = TextEditingController(
    text: widget.limit == 0 ? '0' : formatUsageAmount(widget.limit),
  );
  bool _invalid = false;

  @override
  void dispose() {
    _warning.dispose();
    _limit.dispose();
    super.dispose();
  }

  void _save() {
    final warningText = _warning.text.trim();
    final warning = warningText.isEmpty ? 0 : parseUsageAmount(warningText);
    final limit = widget.limitEditable ? parseUsageAmount(_limit.text) : null;
    if (warning == null ||
        (warning == 0 && warningText.isNotEmpty) ||
        (widget.limitEditable && limit == null)) {
      setState(() => _invalid = true);
      return;
    }
    Navigator.pop<UsageThresholdsValue>(context, (
      warning: warning,
      limit: limit,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    Widget row(
      String label,
      TextEditingController controller, {
      bool first = false,
    }) => FormRow(
      title: label,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Flexible(
            child: FormRowTextField(
              controller: controller,
              hintText: first ? l.disabled : '0',
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: first && widget.limitEditable
                  ? TextInputAction.next
                  : TextInputAction.done,
              onFieldSubmitted: first && widget.limitEditable
                  ? null
                  : (_) => _save(),
            ),
          ),
          Text(TrafficUnit.GB.name, style: context.listCaptionStyle),
        ],
      ),
    );
    return FormPage(
      title: l.usageThresholds,
      onSave: _save,
      error: !_invalid
          ? null
          : widget.limitEditable
          ? l.usageThresholdsInvalid
          : l.syncWarningHint,
      children: [
        generateSection(
          title: widget.peerAddress,
          items: [
            row(l.syncWarnAt, _warning, first: true),
            if (widget.limitEditable)
              row(l.syncLimit, _limit)
            else
              FormRow(
                title: l.syncLimit,
                trailing: Text(switch (widget.limit) {
                  null => '—',
                  0 => l.usageUnlimited,
                  final bytes => bytes.traffic.show,
                }),
              ),
          ],
          footer: widget.limitEditable
              ? l.usageThresholdsHint
              : l.syncWarningHint,
        ),
      ],
    );
  }
}
