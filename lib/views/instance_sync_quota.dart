import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/usage_limit_dialog.dart';
import 'package:flutter/widgets.dart';

class SyncQuotaDialog extends StatefulWidget {
  const SyncQuotaDialog({
    super.key,
    required this.address,
    required this.bytes,
    required this.warning,
  });
  final String address;
  final int bytes;
  final bool warning;
  @override
  State<SyncQuotaDialog> createState() => _SyncQuotaDialogState();
}

class _SyncQuotaDialogState extends State<SyncQuotaDialog> {
  late final _controller = TextEditingController(
    text: widget.bytes == 0 && !widget.warning
        ? '0'
        : formatUsageAmount(widget.bytes),
  );
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int? get _bytes {
    final text = _controller.text.trim();
    if (widget.warning && text.isEmpty) return 0;
    final value = parseUsageAmount(text);
    return widget.warning && value == 0 ? null : value;
  }

  void _save() {
    if (_bytes case final value?) Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return AlertDialog(
      title: widget.warning ? l.syncWarningTitle : l.usageLimit,
      hasFields: true,
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(
          onPressed: _bytes != null ? _save : null,
          child: Text(l.save),
        ),
      ],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Text(
            widget.address,
            textAlign: TextAlign.center,
            style: AppTextStyle.subheadline.of(context, emphasized: true),
          ),
          TextField(
            autofocus: true,
            controller: _controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              suffixText: 'GB',
              hintText: widget.warning ? l.disabled : '0',
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _save(),
          ),
          Text(
            widget.warning ? l.syncWarningHint : l.usageLimitHint,
            textAlign: TextAlign.center,
            style: context.listCaptionStyle,
          ),
        ],
      ),
    );
  }
}
