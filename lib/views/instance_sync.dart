import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/features/form/form.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class InstanceSyncSection extends ConsumerStatefulWidget {
  const InstanceSyncSection({super.key});

  @override
  ConsumerState<InstanceSyncSection> createState() =>
      _InstanceSyncSectionState();
}

class _InstanceSyncSectionState extends ConsumerState<InstanceSyncSection> {
  final _results = <SyncPeer, bool>{};
  final _fade = <SyncPeer, Timer>{};
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final timer in _fade.values) {
      timer.cancel();
    }
    super.dispose();
  }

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

  void _result(SyncPeer peer, bool ack) {
    if (!mounted) return;
    _fade.remove(peer)?.cancel();
    setState(() => _results[peer] = ack);
    if (ack) {
      _fade[peer] = Timer(const Duration(seconds: 2), () {
        _fade.remove(peer);
        if (mounted) setState(() => _results.remove(peer));
      });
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
    return generateSection(
      title: l.instanceSync,
      footer:
          _error ??
          (current.hasError
              ? userFacingErrorMessage(current.error!, l)
              : l.instanceSyncHint),
      items: [
        if (settings == null)
          ListItem(
            title: Text(l.instanceSync),
            trailing: current.hasError
                ? TonalButton(
                    label: l.retry,
                    onPressed: () => ref.invalidate(instanceSyncProvider),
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
                      await _edit(settings, receiver: true, enable: enabled);
                    } else {
                      await controller.save(
                        SyncSettings(
                          receiver: (
                            enabled: enabled,
                            port: receiver.port,
                            secret: receiver.secret,
                          ),
                          peers: settings.peers,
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
          for (final peer in settings.peers)
            ListItem(
              key: ValueKey(peer.address),
              title: Text(peer.address),
              onTap: _busy
                  ? null
                  : () => _run(() => _edit(settings, peer: peer)),
              subtitle: _results[peer] == false
                  ? Text(l.syncNotAcknowledged)
                  : null,
              trailing: AnimatedOpacity(
                opacity: _results[peer] == true ? 1 : 0,
                duration: const Duration(milliseconds: 250),
                child: GlyphIcon(
                  AppGlyphs.check,
                  color: context.colorScheme.success,
                ),
              ),
            ),
          ListItem(
            title: Text(l.syncAddPeer),
            onTap: _busy ? null : () => _run(() => _edit(settings)),
          ),
          if (settings.peers.isNotEmpty)
            ListItem(
              title: Text(l.syncPushAll),
              trailing: _busy ? const ActivityIndicator(size: 16) : null,
              onTap: _busy
                  ? null
                  : () => _run(() {
                      for (final timer in _fade.values) {
                        timer.cancel();
                      }
                      _fade.clear();
                      _results.clear();
                      return controller.pushAll(_result);
                    }),
            ),
        ],
      ],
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
  String? _error;

  @override
  void dispose() {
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
    final issue = switch (widget.receiver) {
      true when port == null || port < 1024 || port > 65535 => l.syncPortHint,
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
        SyncSettings(receiver: widget.settings.receiver, peers: peers),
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
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
