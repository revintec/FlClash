import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod/misc.dart' show ProviderBase;

class UsageRow extends StatelessWidget {
  const UsageRow({
    super.key,
    required this.name,
    required this.subtitle,
    required this.up,
    required this.down,
    required this.onTap,
    this.selected = false,
  });

  final String name, subtitle;
  final int up, down;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final amounts = Text(
      '↑ ${up.traffic.show}\n↓ ${down.traffic.show}',
      maxLines: 2,
      textAlign: TextAlign.end,
    );
    final row = ListItem(
      title: Text(
        name.isEmpty ? context.appLocalizations.unknown : name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
      trailing: selected
          ? Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [const SelectionCheck(), amounts],
            )
          : amounts,
      onTap: onTap,
    );
    return selected ? Semantics(selected: true, child: row) : row;
  }
}

class UsageStatus extends StatelessWidget {
  const UsageStatus({
    super.key,
    this.loading = false,
    this.remote = false,
    this.retry,
  });

  final bool loading;
  final bool remote;
  final VoidCallback? retry;

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    if (loading) return const Center(child: ActivityIndicator.page());
    return NullStatus(
      illustration: NullStatusIllustration.connections,
      label: retry == null
          ? l.noData
          : remote
          ? l.usagePeerUnavailable
          : l.error,
      action: retry == null
          ? null
          : TextButton(onPressed: retry, child: Text(l.retry)),
    );
  }
}

class SliverUsageRows<T> extends ConsumerStatefulWidget {
  const SliverUsageRows({
    super.key,
    required this.pageProvider,
    this.firstPage,
    this.onLoadMore,
    required this.remote,
    required this.rowBuilder,
  });

  final ProviderBase<AsyncValue<List<T>>> Function(int) pageProvider;
  final List<T>? firstPage;
  final VoidCallback? onLoadMore;
  final bool remote;
  final Widget Function(BuildContext, T) rowBuilder;

  @override
  ConsumerState<SliverUsageRows<T>> createState() => _SliverUsageRowsState<T>();
}

class _SliverUsageRowsState<T> extends ConsumerState<SliverUsageRows<T>> {
  int _lastPage = 0;

  void _load(int page) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || page <= _lastPage) return;
      setState(() => _lastPage = page);
      widget.onLoadMore?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final pages = <List<T>>[];
    var count = 0;
    int? next;
    VoidCallback? retry;
    var more = true;
    for (var page = 0; page <= _lastPage; page++) {
      final provider = widget.pageProvider(page);
      final result = page == 0 && widget.firstPage != null
          ? AsyncData(widget.firstPage!)
          : ref.watch(provider);
      final rows = result.value;
      if (result.hasError) retry = () => ref.invalidate(provider);
      if (page == 0 && (retry != null || rows == null || rows.isEmpty)) {
        return SliverFillRemaining(
          hasScrollBody: false,
          child: UsageStatus(
            loading: retry == null && rows == null,
            remote: widget.remote,
            retry: retry,
          ),
        );
      }
      if (retry != null || rows == null) break;
      pages.add(rows);
      count += rows.length.clamp(0, usagePageSize);
      more = rows.length > usagePageSize;
      if (!more) break;
      if (page == _lastPage) next = page + 1;
    }
    return SliverPrismList(
      itemCount: count + (more ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < count) {
          final row = pages[index ~/ usagePageSize][index % usagePageSize];
          return widget.rowBuilder(context, row);
        }
        if (next != null) _load(next);
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Center(
            child: retry == null
                ? const ActivityIndicator()
                : TextButton(
                    onPressed: retry,
                    child: Text(context.appLocalizations.retry),
                  ),
          ),
        );
      },
    );
  }
}
