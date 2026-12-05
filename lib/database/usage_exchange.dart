import 'dart:convert';

import 'package:fl_clash/database/usage.dart';

typedef UsagePageQuery = ({
  bool byApp,
  DateTime? day,
  String search,
  int page,
  String? process,
});

String encodeUsageQuery(UsagePageQuery q) => jsonEncode({
  'byApp': q.byApp,
  'day': q.day?.toIso8601String().split('T').first,
  'search': q.search,
  'page': q.page,
  'process': q.process,
});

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

List<UsageLine> decodeUsagePage(String raw) {
  final rows = jsonDecode(raw) as List;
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
