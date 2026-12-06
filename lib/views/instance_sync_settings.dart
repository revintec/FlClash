import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/widgets/usage_limit_dialog.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InstanceSyncSettingsView extends ConsumerStatefulWidget {
  const InstanceSyncSettingsView({super.key});

  @override
  ConsumerState<InstanceSyncSettingsView> createState() =>
      _InstanceSyncSettingsViewState();
}

class _InstanceSyncSettingsViewState
    extends ConsumerState<InstanceSyncSettingsView> {
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() work) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await work();
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _error = userFacingErrorMessage(error, context.appLocalizations),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(
    SyncSettings settings, {
    bool receiver = false,
    SyncPeer? peer,
    bool? enable,
  }) async {
    final result = await showFormSheet<SyncSettings>(
      context: context,
      builder: (_) => _SyncForm(
        settings: settings,
        receiver: receiver,
        peer: peer,
        enable: enable,
      ),
    );
    if (result != null && mounted) {
      await ref.read(instanceSyncProvider.notifier).save(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final current = ref.watch(instanceSyncProvider);
    final settings = current.value;
    final receiver = settings?.receiver;
    final status = ref.watch(syncStatusProvider);
    final controller = ref.read(instanceSyncProvider.notifier);
    final version = ref.watch(syncAppVersionProvider);
    return Scaffold(
      title: l.syncSettings,
      body: Builder(
        builder: (context) => ListView(
          padding: context.listInsets.page(
            top: context.sectionsTopPadding,
            bottom: 20 + context.bottomInset,
          ),
          children: [
            generateSection(
              title:
                  '${l.usageThisDevice} · $version · ${l.syncProtocolLabel(instanceSyncProtocolVersion)}',
              footer:
                  _error ??
                  (current.hasError
                      ? userFacingErrorMessage(current.error!, l)
                      : null),
              items: [
                if (settings == null)
                  ListItem(
                    title: Text(l.syncReceive),
                    trailing: current.hasError
                        ? TonalButton(
                            label: l.retry,
                            onPressed: () =>
                                ref.invalidate(instanceSyncProvider),
                          )
                        : const ActivityIndicator(size: 16),
                  )
                else ...[
                  ListItem.toggle(
                    title: Text(l.syncReceive),
                    subtitle: Text(
                      receiver?.enabled != true
                          ? l.disabled
                          : switch (status) {
                              'ready' => 'utun4 · ${receiver!.port}',
                              'failed' => l.syncBindFailed,
                              _ => l.syncWaiting,
                            },
                    ),
                    value: receiver?.enabled ?? false,
                    onChanged: _busy
                        ? null
                        : (enabled) => _run(() async {
                            if (receiver == null) {
                              await _edit(
                                settings,
                                receiver: true,
                                enable: enabled,
                              );
                            } else {
                              await controller.save(
                                SyncSettings(
                                  receiver: (
                                    enabled: enabled,
                                    port: receiver.port,
                                    secret: receiver.secret,
                                  ),
                                  peers: settings.peers,
                                  warnings: settings.warnings,
                                ),
                              );
                            }
                          }),
                  ),
                  if (receiver != null)
                    ListItem(
                      title: Text(l.syncReceiverSettings),
                      onTap: _busy
                          ? null
                          : () => _run(() => _edit(settings, receiver: true)),
                    ),
                ],
              ],
            ),
            if (settings != null)
              generateSection(
                title: l.syncDestinations,

                items: [
                  for (final peer in settings.peers)
                    ListItem(
                      key: ValueKey(peer.address),
                      title: Text(peer.address),
                      onTap: _busy
                          ? null
                          : () => _run(() => _edit(settings, peer: peer)),
                      subtitle: Text(
                        (settings.warnings[peer.address] ?? 0) > 0
                            ? '${l.syncWarnAt}: ${settings.warnings[peer.address]!.traffic.show}'
                            : l.disabled,
                      ),
                      trailing: const GlyphIcon(AppGlyphs.chevronForward),
                    ),
                  ListItem(
                    title: Text(l.syncAddPeer),
                    onTap: _busy ? null : () => _run(() => _edit(settings)),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _SyncForm extends StatefulWidget {
  final SyncSettings settings;
  final bool receiver;
  final bool? enable;
  final SyncPeer? peer;
  const _SyncForm({
    required this.settings,
    required this.receiver,
    this.enable,
    this.peer,
  });

  @override
  State<_SyncForm> createState() => _SyncFormState();
}

class _SyncFormState extends State<_SyncForm> {
  late final _target = TextEditingController(
    text: widget.receiver
        ? '${widget.settings.receiver?.port ?? defaultSyncPort}'
        : widget.peer?.address,
  );
  late final _secret = TextEditingController(
    text: widget.receiver
        ? widget.settings.receiver?.secret ?? newSyncSecret()
        : widget.peer?.secret,
  );
  late final _warning = TextEditingController(
    text: formatUsageAmount(widget.settings.warnings[widget.peer?.address]),
  );
  String? _error;

  @override
  void dispose() {
    _warning.dispose();
    _target.dispose();
    _secret.dispose();
    super.dispose();
  }

  void _submit() {
    final l = context.appLocalizations;
    final target = _target.text.trim();
    final secret = _secret.text;
    final port = int.tryParse(target);
    final address = syncAddress(target);
    final peers = [...widget.settings.peers];
    final warn = parseUsageAmount(_warning.text);
    final issue = switch (widget.receiver) {
      true when port == null || port < 1024 || port > 65535 => l.syncPortHint,
      false
          when _warning.text.trim().isNotEmpty && (warn == null || warn == 0) =>
        l.syncWarningHint,
      false when address == null => l.syncAddressHint(defaultSyncPort),
      false
          when peers.any(
            (p) => p != widget.peer && syncAddress(p.address) == address,
          ) =>
        l.existsTip(target),
      _ when secret.trim().length < 16 => l.syncSecretHint,
      _ => null,
    };
    if (issue != null) {
      setState(() => _error = issue);
      return;
    }
    if (widget.receiver) {
      Navigator.pop(
        context,
        SyncSettings(
          receiver: (
            port: port!,
            secret: secret,
            enabled:
                widget.enable ?? widget.settings.receiver?.enabled ?? false,
          ),
          peers: peers,
          warnings: widget.settings.warnings,
        ),
      );
    } else {
      final next = (address: target, secret: secret);
      final index = widget.peer == null ? -1 : peers.indexOf(widget.peer!);
      if (index < 0) {
        peers.add(next);
      } else {
        peers[index] = next;
      }
      Navigator.pop(
        context,
        SyncSettings(
          receiver: widget.settings.receiver,
          peers: peers,
          warnings: {...widget.settings.warnings}
            ..remove(widget.peer?.address)
            ..addAll({if (warn != null && warn > 0) target: warn}),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    return FormPage(
      title: widget.receiver ? l.syncReceiverSettings : l.syncDestination,
      onSave: _submit,
      error: _error,
      children: [
        generateSection(
          items: [
            FormRow(
              title: widget.receiver ? l.port : l.address,
              trailing: FormRowTextField(
                controller: _target,
                hintText: widget.receiver ? null : 'host:port',
                autocorrect: false,
                keyboardType: widget.receiver
                    ? TextInputType.number
                    : TextInputType.url,
                textInputAction: TextInputAction.next,
                inputFormatters: widget.receiver
                    ? [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ]
                    : TextInputLimits.limit(TextInputLimits.uri),
              ),
            ),
            FormRow(
              title: l.networkSecret,
              trailing: FormRowSecretTextField(
                controller: _secret,
                inputFormatters: TextInputLimits.limit(
                  TextInputLimits.password,
                ),
                onFieldSubmitted: (_) => _submit(),
              ),
            ),
          ],
        ),
        if (!widget.receiver)
          generateSection(
            title: l.syncWarningTitle,
            footer: l.syncWarningHint,
            items: [
              FormRow(
                title: '${l.syncWarnAt} (GB)',
                trailing: FormRowTextField(
                  controller: _warning,
                  hintText: l.disabled,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
            ],
          ),
        if (widget.peer != null)
          generateSection(
            items: [
              FormRow(
                title: l.delete,
                titleStyle: TextStyle(color: context.colorScheme.error),
                onPressed: () => Navigator.pop(
                  context,
                  SyncSettings(
                    receiver: widget.settings.receiver,
                    peers: [...widget.settings.peers]..remove(widget.peer),
                    warnings: {...widget.settings.warnings}
                      ..remove(widget.peer?.address),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
