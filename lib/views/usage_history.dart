import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/common.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/ui/icons/icons.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class UsageHistoryView extends ConsumerStatefulWidget {
  const UsageHistoryView({super.key});

  @override
  ConsumerState<UsageHistoryView> createState() => _UsageHistoryViewState();
}

class _UsageHistoryViewState extends ConsumerState<UsageHistoryView> {
  bool _byApp = true;
  String _search = '';
  String? _process;
  DateTime? _day;
  int _page = 0;
  String? _source;

  void _change(VoidCallback change) => setState(() {
    change();
    _page = 0;
  });

  void _selectSource(String? source) => _change(() {
    _source = source;
    _process = null;
    _byApp = true;
  });

  Future<void> _chooseDate() async {
    final l = context.appLocalizations;
    final date = await dialogs.showCommonDialog<String>(
      context: context,
      child: InputDialog(
        title: l.usageSelectDate,
        value: (_day ?? DateTime.now()).show,
        hintText: 'YYYY-MM-DD',
        selectAll: true,
        maxLength: 10,
        validator: (s) => s != null && DateTime.tryParse(s)?.show == s
            ? null
            : l.usageInvalidDate,
      ),
    );
    if (date != null && mounted) _change(() => _day = DateTime.parse(date));
  }

  void _details(UsageLine row) {
    final l = context.appLocalizations;
    final last = DateTime.fromMillisecondsSinceEpoch(row.seen).showFull;
    dialogs.showAlert(
      title: row.host.isEmpty ? l.connection : row.host,
      message: TextSpan(
        text: [
          '${l.app}: ${row.app.isEmpty ? l.unknown : row.app}',
          '${l.start}: ${DateTime.fromMillisecondsSinceEpoch(row.start).showFull}',
          '${l.usageLastSeen}: $last',
          if (row.profile.isNotEmpty) '${l.profile}: ${row.profile}',
          if (row.outbound.isNotEmpty)
            '${l.outboundExit}: ${row.outbound} · ${row.proxied ? l.ipFlagProxy : l.direct}',
          if (row.rule.isNotEmpty) '${l.rule}: ${row.rule}',
          if (row.source.isNotEmpty) '${l.source}: ${row.source}',
          if (row.network.isNotEmpty)
            '${l.protocol}: ${row.network.toUpperCase()}',
          if (row.auxiliary) l.usageInternalTransport,
          if (row.port != 0) '${l.port}: ${row.port}',
          if (row.closed && row.failure.isEmpty)
            '${l.status}: ${l.connectionClosed}',
          if (ConnectionFailureKind.values.asNameMap()[row.failure]
              case final kind?)
            '${l.status}: ${kind.label}',
          '${l.upload}: ${row.up.traffic.show}',
          '${l.download}: ${row.down.traffic.show}',
        ].join('\n'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.appLocalizations;
    final destinations = ref.watch(usageDestinationsProvider);
    ref.listen(usageDestinationsProvider, (_, next) {
      if (_source != null && !next.contains(_source)) _selectSource(null);
    });
    final source = _source;
    final provider = source == null
        ? usageHistoryProvider(
            byApp: _byApp,
            day: _day,
            search: _search,
            page: _page,
            process: _process,
          )
        : remoteUsageHistoryProvider(source, (
            byApp: _byApp,
            day: _day,
            search: _search,
            page: _page,
            process: _process,
          ));
    final result = ref.watch(provider);
    final rows = result.value ?? const <UsageLine>[];
    return Scaffold(
      title: l.usageHistory,
      searchState: AppBarSearchState(
        onSearch: (value) => _change(() => _search = value.trim()),
      ),
      menuItems: [
        if (source != null)
          PopupMenuItem(
            label: l.usageRefresh,
            onPressed: () => ref.invalidate(provider),
          ),
        PopupMenuItem(
          label: l.app,
          checked: _byApp,
          onPressed: () => _change(() {
            _byApp = true;
            _process = null;
          }),
        ),
        PopupMenuItem(
          label: l.connections,
          checked: !_byApp,
          onPressed: () => _change(() {
            _byApp = false;
            _process = null;
          }),
        ),
        PopupMenuItem(label: l.usageSelectDate, onPressed: _chooseDate),
        PopupMenuItem(
          label: l.usageAllDates,
          checked: _day == null,
          onPressed: () => _change(() => _day = null),
        ),
      ],
      body: Builder(
        builder: (context) => Padding(
          padding: context.listInsets.page().copyWith(
            top: context.contentTopPadding,
            bottom: context.bottomInset,
          ),
          child: Column(
            children: [
              if (destinations.isNotEmpty)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: PopupAnchor(
                    targetBuilder: (open) => TextButton(
                      onPressed: open,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              source ?? l.usageThisDevice,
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
                        PopupMenuItem(
                          label: l.usageThisDevice,
                          checked: source == null,
                          onPressed: () => _selectSource(null),
                        ),
                        for (final address in destinations)
                          PopupMenuItem(
                            label: address,
                            checked: source == address,
                            onPressed: () => _selectSource(address),
                          ),
                      ],
                    ),
                  ),
                ),
              Row(
                children: [
                  Flexible(
                    child: TextButton(
                      onPressed: () => _change(() {
                        _byApp = !_byApp;
                        _process = null;
                      }),
                      child: Text(
                        _byApp
                            ? l.app
                            : (_process == ''
                                  ? l.unknown
                                  : _process ?? l.connections),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  Flexible(
                    child: TextButton(
                      onPressed: _chooseDate,
                      child: Text(_day?.show ?? l.usageAllDates),
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: l.usagePrevious,
                    onPressed: _page == 0
                        ? null
                        : () => setState(() => _page--),
                    icon: const GlyphIcon(AppGlyphs.chevronBack),
                  ),
                  Text('${_page + 1}'),
                  IconButton(
                    tooltip: l.usageNext,
                    onPressed: rows.length <= usagePageSize
                        ? null
                        : () => setState(() => _page++),
                    icon: const GlyphIcon(AppGlyphs.chevronForward),
                  ),
                ],
              ),
              Expanded(
                child: result.hasError
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (source != null)
                              Text(
                                l.usagePeerUnavailable,
                                textAlign: TextAlign.center,
                              ),
                            TextButton(
                              onPressed: () => ref.invalidate(provider),
                              child: Text(l.retry),
                            ),
                          ],
                        ),
                      )
                    : NullStatusSwitcher(
                        isLoading: result.isLoading && !result.hasValue,
                        isEmpty: rows.isEmpty,
                        nullStatus: NullStatus(
                          label: l.noData,
                          illustration: NullStatusIllustration.connections,
                        ),
                        child: PrismListView(
                          key: ValueKey((
                            source,
                            _byApp,
                            _page,
                            _day,
                            _search,
                            _process,
                          )),
                          itemCount: rows.length.clamp(0, usagePageSize),
                          itemBuilder: (context, i) {
                            final row = rows[i];
                            final app = row.app.isEmpty ? l.unknown : row.app;
                            return ListItem(
                              title: Text(
                                _byApp
                                    ? app
                                    : row.host.isEmpty
                                    ? l.unknown
                                    : row.host,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                _byApp
                                    ? '${l.connections}: ${row.count}'
                                    : [
                                        DateTime.fromMillisecondsSinceEpoch(
                                          row.start,
                                        ).showFull,
                                        app,
                                        if (row.profile.isNotEmpty) row.profile,
                                        if (row.outbound.isNotEmpty)
                                          row.outbound,
                                      ].join(' · '),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              trailing: Text(
                                '↑ ${row.up.traffic.show}\n↓ ${row.down.traffic.show}',
                                maxLines: 2,
                                textAlign: TextAlign.end,
                              ),
                              onTap: _byApp
                                  ? () => _change(() {
                                      _byApp = false;
                                      _process = row.app;
                                    })
                                  : () => _details(row),
                            );
                          },
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
