import 'dart:math' as math;

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/usage_exchange.dart';
import 'package:fl_clash/database/usage_report.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/providers/usage_history.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'usage_history/chart.dart';
import 'usage_history/detail.dart';
import 'usage_history/legacy.dart';
import 'usage_history/rows.dart';
import 'usage_history/series.dart';

class UsageHistoryView extends ConsumerStatefulWidget {
  const UsageHistoryView({super.key});

  @override
  ConsumerState<UsageHistoryView> createState() => _UsageHistoryViewState();
}

class _UsageHistoryViewState extends ConsumerState<UsageHistoryView> {
  bool _byApp = true;
  String _search = '';
  String? _app;
  String? _domain;
  String? _source;
  UsageRange? _window;
  UsageRange? _date;
  UsageRange? _selection;
  UsageSort _sort = UsageSort.total;

  void _selectSource(String? source) => setState(() {
    _source = source;
    _byApp = true;
    _app = null;
    _domain = null;
    _selection = null;
    _window = null;
    _date = null;
  });

  void _backToApps() => setState(() {
    _app = null;
    _domain = null;
    _byApp = true;
  });

  void _openApp(String app) => setState(() {
    _app = app;
    _domain = null;
    _byApp = false;
  });

  Future<void> _chooseDate(UsageRange? window) async {
    final l = context.appLocalizations;
    final initial = window == null
        ? DateTime.now()
        : DateTime.fromMillisecondsSinceEpoch(window.start * usageSliceMs);
    final date = await dialogs.showCommonDialog<String>(
      context: context,
      child: InputDialog(
        title: l.usageSelectDate,
        value: initial.show,
        hintText: 'YYYY-MM-DD',
        selectAll: true,
        maxLength: 10,
        validator: (s) =>
            s != null &&
                DateTime.tryParse(s)?.show == s &&
                DateTime.parse(s).millisecondsSinceEpoch >= 0
            ? null
            : l.usageInvalidDate,
      ),
    );
    if (date == null || !mounted) return;
    final day = DateTime.parse(date);
    final next = DateTime(day.year, day.month, day.day + 1);
    final range = (
      start: day.millisecondsSinceEpoch ~/ usageSliceMs,
      end: next.millisecondsSinceEpoch ~/ usageSliceMs,
    );
    setState(() {
      _date = range;
      _window = range.aligned;
      _selection = range == _window ? null : range;
    });
  }

  Widget _sourcePicker(List<String> destinations) {
    final l = context.appLocalizations;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: PopupAnchor(
        targetBuilder: (open) => TextButton(
          onPressed: open,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  _source ?? l.usageThisDevice,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const GlyphIcon(AppGlyphs.chevronDown),
            ],
          ),
        ),
        popupBuilder: (_) => PopupMenu(
          maxVisibleItems: 7,
          items: [
            for (final address in <String?>[null, ...destinations])
              PopupMenuItem(
                label: address ?? l.usageThisDevice,
                checked: _source == address,
                onPressed: () => _selectSource(address),
              ),
          ],
        ),
      ),
    );
  }

  Widget _listToolbar({required bool legacy}) {
    final l = context.appLocalizations;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (_app case final app?)
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: _backToApps,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const GlyphIcon(AppGlyphs.chevronBack),
                      Flexible(
                        child: Text(
                          app.isEmpty ? l.unknown : app,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SegmentedControl<bool>(
                  segments: legacy
                      ? [(true, l.app), (false, l.connections)]
                      : [(true, l.app), (false, l.domain)],
                  value: _byApp,
                  size: TonalButtonSize.section,
                  onChanged: (byApp) => setState(() {
                    _byApp = byApp;
                    _domain = null;
                  }),
                ),
              ),
            ),
          if (legacy)
            TextButton(
              onPressed: () => _chooseDate(_date),
              child: Text(_legacyDay?.show ?? l.usageAllDates),
            )
          else
            PopupAnchor(
              targetBuilder: (open) => IconButton(
                tooltip: l.sort,
                onPressed: open,
                icon: const GlyphIcon(AppGlyphs.sort),
              ),
              popupBuilder: (_) => PopupMenu(
                items: [
                  for (final (sort, label) in [
                    (UsageSort.name, l.name),
                    (UsageSort.upload, l.upload),
                    (UsageSort.download, l.download),
                    (UsageSort.total, l.totalTraffic),
                  ])
                    PopupMenuItem(
                      label: label,
                      checked: _sort == sort,
                      onPressed: () => setState(() => _sort = sort),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  DateTime? get _legacyDay => _date == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(_date!.start * usageSliceMs);

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final destinations = ref.watch(usageDestinationsProvider);
    ref.listen(usageDestinationsProvider, (_, next) {
      if (_source != null && !next.contains(_source)) _selectSource(null);
    });
    final source = _source;
    final overviewProvider = usageOverviewProvider(source);
    final result = ref.watch(overviewProvider);
    final bounds = result.value?.bounds;
    final legacyApps = result.value?.legacyApps;
    final legacy = legacyApps != null && source != null;
    UsagePageQuery legacyQuery(int page) => (
      byApp: _byApp,
      day: _legacyDay,
      search: _search,
      page: page,
      process: _app,
    );
    final extent = bounds == null
        ? null
        : (
            start: math.min(bounds.start, _date?.start ?? bounds.start),
            end: math.max(bounds.end, _date?.end ?? bounds.end),
          ).browsingBounds;
    final view = bounds == null ? null : _window ?? bounds.recent;
    final scope = view == null
        ? null
        : (range: _selection ?? view, app: _app, search: _search);
    final range = scope?.range;
    final total = range == null
        ? null
        : ref.watch(
            usageChartProvider(
              source,
              (start: range.start, step: range.length),
              null,
              '',
              count: 1,
            ).select((result) {
              final bin = result.value?.firstOrNull;
              return result.hasError || bin == null ? null : bin.up + bin.down;
            }),
          );
    final domainChart = result.value?.domainChart ?? false;
    return PopScope(
      canPop: _app == null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _app != null) _backToApps();
      },
      child: Scaffold(
        title: l.usageHistory,
        backAction: _app == null ? null : _backToApps,
        searchState: AppBarSearchState(
          onSearch: (value) => setState(() {
            _search = value.trim();
            _domain = null;
          }),
        ),
        menuItems: [
          if (source != null)
            PopupMenuItem(
              label: l.usageRefresh,
              onPressed: () {
                ref.invalidate(overviewProvider);
                if (legacy) {
                  ref.invalidate(legacyUsagePageProvider);
                } else {
                  ref.invalidate(usageChartProvider);
                  ref.invalidate(usageGroupsProvider);
                }
              },
            ),
          PopupMenuItem(
            label: l.usageSelectDate,
            onPressed: () => _chooseDate(legacy ? _date : view),
          ),
          PopupMenuItem(
            label: l.usageAllDates,
            checked: legacy
                ? _date == null
                : view != null &&
                      view == bounds?.browsingBounds &&
                      _selection == null,
            onPressed: () => setState(() {
              _date = null;
              _window = bounds?.browsingBounds;
              _selection = null;
            }),
          ),
        ],
        body: Builder(
          builder: (context) {
            final ready =
                !result.hasError &&
                extent != null &&
                view != null &&
                scope != null;
            final header = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (destinations.isNotEmpty) _sourcePicker(destinations),
                if (ready)
                  UsageHistoryChart(
                    key: ValueKey((_source, _app, _domain, _search)),
                    source: _source,
                    app: _app,
                    domain: _domain,
                    search: _search,
                    bounds: extent,
                    window: view,
                    selection: _selection,
                    onWindow: (next) => setState(() {
                      _window = next;
                      _selection = null;
                    }),
                    onSelect: (range) => setState(() {
                      _window ??= view;
                      _selection = range;
                    }),
                  ),
                if (legacy && !result.hasError)
                  Text(
                    l.usageLegacyPeer,
                    style: AppTextStyle.footnote.of(context),
                  ),
                if (ready || (legacy && !result.hasError))
                  _listToolbar(legacy: legacy),
              ],
            );
            final list = legacy && !result.hasError
                ? SliverLegacyUsage(
                    source: source,
                    apps: legacyApps,
                    query: legacyQuery,
                    onApp: _openApp,
                  )
                : ready
                ? SliverUsageRows<UsageGroup>(
                    onLoadMore: _window == null
                        ? () => setState(() => _window = view)
                        : null,
                    pageProvider: (page) =>
                        usageGroupsProvider(source, scope, _byApp, _sort, page),
                    remote: source != null,
                    rowBuilder: (context, row) => UsageRow(
                      name: row.name,
                      subtitle: [
                        if (total != null)
                          usageShare(row.up + row.down, total, l.localeName),
                        '${l.connections}: ${row.count}',
                      ].join(' · '),
                      selected: !_byApp && _domain == row.name,
                      up: row.up,
                      down: row.down,
                      onTap: _byApp
                          ? () => _openApp(row.name)
                          : () {
                              if (domainChart) {
                                setState(() => _domain = row.name);
                              }
                              showNestedSheet<void>(
                                context,
                                builder: (_) => UsageDomainDetail(
                                  group: row,
                                  scope: scope,
                                  source: _source,
                                  domainChart: domainChart,
                                ),
                              );
                            },
                    ),
                  )
                : SliverFillRemaining(
                    hasScrollBody: false,
                    child: UsageStatus(
                      loading: result.isLoading && !result.hasError,
                      remote: _source != null,
                      retry: result.hasError
                          ? () => ref.invalidate(overviewProvider)
                          : null,
                    ),
                  );
            return Padding(
              padding: context.listInsets.page().copyWith(
                top: context.contentTopPadding,
                bottom: 0,
              ),
              child: LayoutBuilder(
                builder: (context, size) {
                  final pinChart =
                      size.maxHeight >=
                      360 + 6 * MediaQuery.textScalerOf(context).scale(17);
                  final scroll = CustomScrollView(
                    key: ValueKey((
                      source,
                      scope,
                      legacy ? legacyQuery(0) : null,
                      _byApp,
                      _sort,
                    )),
                    slivers: [
                      if (!pinChart) SliverToBoxAdapter(child: header),
                      SliverPadding(
                        padding: EdgeInsets.only(
                          bottom: context.bottomInset + 12,
                        ),
                        sliver: list,
                      ),
                    ],
                  );
                  if (!pinChart) return scroll;
                  return Column(
                    children: [
                      header,
                      Expanded(child: scroll),
                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
