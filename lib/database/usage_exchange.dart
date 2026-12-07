import 'dart:convert';

import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/database/usage_report.dart';

typedef UsagePageQuery = ({
  bool byApp,
  DateTime? day,
  String search,
  int page,
  String? process,
});

const UsagePageQuery initialUsagePage = (
  byApp: true,
  day: null,
  page: 0,
  process: null,
  search: '',
);

Map<String, Object?> usagePageFields(UsagePageQuery q) => {
  'byApp': q.byApp,
  'day': q.day?.toIso8601String().split('T').first,
  'search': q.search,
  'page': q.page,
  'process': q.process,
};

String encodeUsageQuery(UsagePageQuery q) => jsonEncode(usagePageFields(q));

UsagePageQuery decodeUsageQuery(String raw) {
  final m = jsonDecode(raw) as Map<String, dynamic>;
  final byApp = m['byApp'];
  final search = m['search'];
  final page = m['page'];
  final date = m['day'];
  final process = m['process'];
  if (byApp is! bool ||
      search is! String ||
      search.length > 512 ||
      page is! int ||
      page < 0 ||
      page > 1000000 ||
      (process != null && (process is! String || process.length > 1024)) ||
      (date != null && (date is! String || date.length != 10))) {
    throw const FormatException('Invalid usage query');
  }
  DateTime? day;
  if (date is String) {
    day = DateTime.tryParse(date);
    if (day == null || day.toIso8601String().split('T').first != date) {
      throw const FormatException('Invalid usage date');
    }
  }
  return (
    byApp: byApp,
    day: day,
    search: search,
    page: page,
    process: process as String?,
  );
}

String encodeUsagePage(List<UsageLine> rows) => jsonEncode([
  for (final r in rows)
    {
      'app': r.app,
      'host': r.host,
      'source': r.source,
      'port': r.port,
      'network': r.network,
      'outbound': r.outbound,
      'rule': r.rule,
      'profile': r.profile,
      'failure': r.failure,
      'start': r.start,
      'seen': r.seen,
      'up': r.up,
      'down': r.down,
      'count': r.count,
      'closed': r.closed,
      'proxied': r.proxied,
      'auxiliary': r.auxiliary,
    },
]);

typedef UsageOverview = ({
  UsageRange? bounds,
  List<UsageLine>? legacyApps,
  bool domainChart,
});

UsageOverview decodeUsageOverview(String raw) => switch (jsonDecode(raw)) {
  null => (bounds: null, legacyApps: null, domainChart: false),
  [final int start, final int end, ...final flags]
      when start >= 0 && end > start && end <= 28800000000 =>
    (
      bounds: (start: start, end: end),
      legacyApps: null,
      domainChart: flags.contains('domainChart'),
    ),
  final List rows when rows.isEmpty || rows.first is Map => (
    bounds: null,
    legacyApps: _decodeRows(rows),
    domainChart: false,
  ),
  _ => throw const FormatException('Invalid usage overview'),
};

List<UsageLine> decodeUsagePage(String raw) =>
    _decodeRows(jsonDecode(raw) as List);

List<UsageLine> _decodeRows(List<dynamic> rows) {
  if (rows.length > usagePageSize + 1) {
    throw const FormatException('Invalid usage page');
  }
  return [
    for (final r in rows.cast<Map<String, dynamic>>())
      (
        app: r['app'] as String,
        host: r['host'] as String,
        source: r['source'] as String,
        port: r['port'] as int,
        network: r['network'] as String,
        outbound: r['outbound'] as String,
        rule: r['rule'] as String,
        profile: r['profile'] as String,
        failure: r['failure'] as String,
        start: r['start'] as int,
        seen: r['seen'] as int,
        up: r['up'] as int,
        down: r['down'] as int,
        count: r['count'] as int,
        closed: r['closed'] as bool,
        proxied: r['proxied'] as bool,
        auxiliary: r['auxiliary'] as bool,
      ),
  ];
}

Map<String, Object?> usageScopeFields(UsageScope scope) => {
  'start': scope.range.start,
  'end': scope.range.end,
  'app': scope.app,
  'search': scope.search,
};

Future<String> serveUsageQuery(UsageDatabase db, String raw) async {
  final m = jsonDecode(raw) as Map<String, dynamic>;
  if (!m.containsKey('report')) {
    final q = decodeUsageQuery(raw);
    return encodeUsagePage(
      await db
          .history(
            byApp: q.byApp,
            day: q.day,
            search: q.search,
            page: q.page,
            process: q.process,
          )
          .first,
    );
  }
  if (m['report'] == 'bounds') {
    final bounds = await db.bounds().first;
    return jsonEncode(
      bounds == null
          ? null
          : [
              bounds.start,
              bounds.end,
              if (m['capabilities'] == true) 'domainChart',
            ],
    );
  }
  final app = m['app'];
  final search = m['search'];
  if ((app != null && (app is! String || app.length > 1024)) ||
      search is! String ||
      search.length > 512) {
    throw const FormatException('Invalid usage filter');
  }
  final start = m['start'];
  const maxTick = 28800000000; // DateTime's upper bound in recorder ticks.
  if (start is! int || start < 0 || start >= maxTick) {
    throw const FormatException('Invalid usage range');
  }
  if (m['report'] == 'chart') {
    final step = m['step'];
    final count = m['count'] ?? usageTileBinCount;
    final domain = m['domain'];
    if (count is! int ||
        count <= 0 ||
        count > usageTileBinCount ||
        step is! int ||
        step <= 0 ||
        step > (count == 1 ? maxTick : maxTick ~/ usageTileBars) ||
        (domain != null && (domain is! String || domain.length > 1024))) {
      throw const FormatException('Invalid usage chart');
    }
    final bins = await db
        .chart(
          (start: start, step: step),
          app as String?,
          search,
          domain: domain as String?,
          count: count,
        )
        .first;
    return jsonEncode([
      for (final b in bins) [b.up, b.down],
    ]);
  }
  final end = m['end'];
  final page = m['page'];
  if (end is! int ||
      end <= start ||
      end > maxTick ||
      page is! int ||
      page < 0 ||
      page > 1000000) {
    throw const FormatException('Invalid usage page');
  }
  final scope = (
    range: (start: start, end: end),
    app: app as String?,
    search: search,
  );
  switch (m['report']) {
    case 'groups':
      final sort = UsageSort.values.asNameMap()[m['sort']];
      final byApp = m['byApp'];
      if (sort == null || byApp is! bool) {
        throw const FormatException('Invalid usage group');
      }
      final groups = await db
          .groups(scope, byApp: byApp, sort: sort, page: page)
          .first;
      return jsonEncode([
        for (final g in groups) [g.name, g.up, g.down, g.count],
      ]);
    case 'connections':
      final domain = m['domain'];
      if (domain is! String || domain.length > 1024) {
        throw const FormatException('Invalid usage domain');
      }
      return encodeUsagePage(
        await db.domainConnections(scope, domain, page).first,
      );
    default:
      throw const FormatException('Unknown usage report');
  }
}
