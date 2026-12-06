import 'dart:async';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/ui/ui.dart';
import 'package:fl_clash/views/instance_sync_quota.dart';
import 'package:fl_clash/views/instance_sync_settings.dart';
import 'package:fl_clash/widgets/sync_usage_bar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum _Control { used, warning, limit }

class InstanceSyncView extends ConsumerStatefulWidget {
  const InstanceSyncView({super.key});
  @override
  ConsumerState<InstanceSyncView> createState() => _InstanceSyncViewState();
}

class _InstanceSyncViewState extends ConsumerState<InstanceSyncView> {
  bool _busy = false;
  final _sending = <SyncPeer>{};
  final _sent = <SyncPeer>{};
  Timer? _clearSent;

  @override
  void dispose() {
    _clearSent?.cancel();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        await dialogs.showAlert(
          context: context,
          title: context.appLocalizations.syncFailed,
          message: TextSpan(
            text: userFacingErrorMessage(error, context.appLocalizations),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openSettings() =>
      pushNestedPage<void>(context, const InstanceSyncSettingsView());
  void _refresh(Iterable<SyncPeer> peers) {
    for (final p in peers) {
      final reading = syncReadingProvider(p);
      if (!ref.read(reading).isLoading) ref.invalidate(reading);
    }
  }

  String? _failure(SyncPeer peer, SyncPeerResult r) {
    final l = context.appLocalizations;
    final reason = syncFailureReason(l, r.status, r.protocol);
    return reason == null
        ? null
        : '${l.failedItem(peer.address, reason)}\n${l.syncVersions(ref.read(syncAppVersionProvider), r.version ?? l.unknown)}';
  }

  Future<void> _send(List<SyncPeer> peers, {required bool all}) =>
      _run(() async {
        final l = context.appLocalizations;
        final ok = await dialogs.showMessage(
          context: context,
          title: all
              ? l.syncSendAllQuestion(peers.length)
              : l.syncSendOneQuestion,
          message: TextSpan(
            text: [
              if (!all) peers.single.address,
              l.syncSendDescription,
            ].join('\n\n'),
          ),
          confirmText: l.send,
        );
        if (ok != true || !mounted) return;
        final errors = <String>[];
        _clearSent?.cancel();
        setState(() {
          _sent.clear();
          _sending.addAll(peers);
        });
        try {
          await ref.read(instanceSyncProvider.notifier).push(peers, (p, r) {
            if (!mounted) return;
            setState(() {
              _sending.remove(p);
              if (r.status == SyncSnapshotResult.applied) _sent.add(p);
            });
            if (_failure(p, r) case final msg?) errors.add(msg);
          });
        } finally {
          if (mounted) {
            setState(_sending.clear);
            if (_sent.isNotEmpty) {
              _clearSent = Timer(const Duration(seconds: 2), () {
                setState(_sent.clear);
              });
            }
          }
        }
        if (mounted && errors.isNotEmpty) {
          await dialogs.showAlert(
            context: context,
            title: l.syncFailed,
            message: TextSpan(text: errors.join('\n\n')),
          );
        }
      });

  Future<void> _edit(SyncPeer p, _Control control) => _run(() async {
    final l = context.appLocalizations;
    final settings = ref.read(instanceSyncProvider).requireValue;
    final reading = ref.read(syncReadingProvider(p)).value;
    final meter = reading?.meter;
    final warning = control == _Control.warning;
    if (!warning && (meter == null || !meter.editable)) return;
    int? bytes;
    if (control == _Control.used) {
      if (await dialogs.showMessage(
            context: context,
            title: l.syncResetQuestion,
            message: TextSpan(
              text:
                  '${p.address}\n\n${l.syncResetMessage(meter!.used.traffic.show)}',
            ),
            destructive: true,
            confirmText: l.syncResetUsage,
          ) !=
          true) {
        return;
      }
    } else {
      bytes = await dialogs.showCommonDialog<int>(
        context: context,
        child: SyncQuotaDialog(
          address: p.address,
          bytes: warning ? settings.warnings[p.address] ?? 0 : meter!.limit,
          warning: warning,
        ),
      );
      if (bytes == null) return;
    }
    if (!mounted) return;
    final latest = ref.read(instanceSyncProvider).requireValue;
    if (!latest.peers.contains(p)) return;
    final controller = ref.read(instanceSyncProvider.notifier);
    if (warning) {
      await controller.save(latest.withWarning(p, bytes!));
      return;
    }
    final result = await controller.changeQuota(p, (
      limit: bytes,
      reset: control == _Control.used,
    ));
    if (!mounted) return;
    if (_failure(p, result) case final reason?) {
      await dialogs.showAlert(
        context: context,
        title: l.syncFailed,
        message: TextSpan(text: reason),
      );
    }
    if (mounted) ref.invalidate(syncReadingProvider(p));
  });

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(instanceSyncProvider);
    final settings = current.value;
    final peers = settings?.peers ?? const <SyncPeer>[];
    final l = context.appLocalizations;
    return Scaffold(
      title: l.instanceSync,
      iconActions: [
        IconButtonData(
          glyph: AppGlyphs.settings,
          tooltip: l.syncSettings,
          onPressed: _busy ? null : _openSettings,
        ),
      ],
      body: Builder(
        builder: (ctx) {
          if (settings == null) {
            return Center(
              child: current.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(userFacingErrorMessage(current.error!, l)),
                        TonalButton(
                          label: l.retry,
                          onPressed: () => ref.invalidate(instanceSyncProvider),
                        ),
                      ],
                    )
                  : const ActivityIndicator(),
            );
          }
          if (peers.isEmpty) {
            return Center(
              child: TonalButton(
                glyph: AppGlyphs.add,
                label: l.syncAddPeer,
                onPressed: _openSettings,
              ),
            );
          }
          return LayoutBuilder(
            builder: (context, box) {
              final compact =
                  box.maxWidth < 650 * MediaQuery.textScalerOf(ctx).scale(1);
              final insets = ctx.listInsets;
              return Padding(
                padding: insets.page(),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          insets.leading,
                          ctx.contentTopPadding,
                          0,
                          12,
                        ),
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l.syncDestinations,
                                  style: AppTextStyle.title3.of(
                                    ctx,
                                    emphasized: true,
                                  ),
                                ),
                                Consumer(
                                  builder: (context, ref, _) {
                                    final ready = peers
                                        .where(
                                          (p) => ref.watch(
                                            syncReadingProvider(p).select(
                                              (s) => s.value?.meter != null,
                                            ),
                                          ),
                                        )
                                        .length;
                                    return Text(
                                      l.syncPollSummary(ready, peers.length),
                                      style: ctx.listCaptionStyle,
                                    );
                                  },
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _refresh(peers),
                                  icon: const GlyphIcon(
                                    AppGlyphs.refresh,
                                    size: 17,
                                  ),
                                  label: Text(l.syncRefresh),
                                ),
                                FilledButton.icon(
                                  onPressed: _busy
                                      ? null
                                      : () => _send(peers, all: true),
                                  icon: const GlyphIcon(
                                    AppGlyphs.send,
                                    size: 17,
                                    fill: 1,
                                  ),
                                  label: Text(l.syncPushAll),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    SliverPrismList(
                      itemCount: peers.length,
                      itemBuilder: (_, i) {
                        final p = peers[i];
                        return ItemPositionProvider(
                          key: ValueKey(p.address),
                          position: ItemPosition.get(i, peers.length),
                          child: _RemoteRow(
                            peer: p,
                            warning: settings.warnings[p.address] ?? 0,
                            compact: compact,
                            busy: _busy,
                            sending: _sending.contains(p),
                            sent: _sent.contains(p),
                            onSend: () => _send([p], all: false),
                            onEdit: (c) => _edit(p, c),
                          ),
                        );
                      },
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 20 + ctx.bottomInset),
                        child: ListFooter(text: l.instanceSyncHint, last: true),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _RemoteRow extends ConsumerWidget {
  const _RemoteRow({
    required this.peer,
    required this.warning,
    required this.compact,
    required this.busy,
    required this.sending,
    required this.sent,
    required this.onSend,
    required this.onEdit,
  });
  final SyncPeer peer;
  final int warning;
  final bool compact, busy, sending, sent;
  final VoidCallback onSend;
  final ValueChanged<_Control> onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.appLocalizations;
    final reading = ref.watch(syncReadingProvider(peer));
    final preview = reading.value;
    final m = preview?.meter;
    final result = preview?.result;
    final info = [
      ?result?.version,
      if (result != null && result.status != SyncSnapshotResult.applied)
        ?syncFailureReason(l, result.status, result.protocol),
      if (reading.hasError) userFacingErrorMessage(reading.error!, l),
      if (m != null && !m.editable) l.syncReadOnly,
    ];
    final remote = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          peer.address,
          style: AppTextStyle.body.of(context, emphasized: true),
        ),
        if (info.isNotEmpty)
          Text(info.join(' · '), style: context.listCaptionStyle),
      ],
    );
    final editable = m?.editable == true && !busy;
    final usage = SyncUsageBar(
      meter: m,
      warning: warning,
      onReset: editable ? () => onEdit(_Control.used) : null,
      onEditWarning: busy ? null : () => onEdit(_Control.warning),
      onEditLimit: editable ? () => onEdit(_Control.limit) : null,
    );
    final send = sending
        ? Semantics(
            label: l.inProgress,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: ActivityIndicator(size: 16),
            ),
          )
        : TonalButton(
            label: l.send,
            glyph: sent ? AppGlyphs.check : null,
            onPressed: busy ? null : onSend,
          );
    return ListItem(
      minTileHeight: 76,
      minVerticalPadding: 10,
      title: compact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Row(
                  spacing: 6,
                  children: [
                    Expanded(child: remote),
                    send,
                  ],
                ),
                usage,
              ],
            )
          : Row(
              spacing: 12,
              children: [
                Expanded(flex: 6, child: remote),
                Expanded(flex: 11, child: usage),
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: send,
                  ),
                ),
              ],
            ),
    );
  }
}
