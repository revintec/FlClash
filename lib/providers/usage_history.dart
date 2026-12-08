import 'dart:convert';

import 'package:fl_clash/common/task_pool.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/database/usage_exchange.dart';
import 'package:fl_clash/database/usage_report.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'generated/usage_history.g.dart';

Duration? _noRetry(int count, Object error) => null;

@Riverpod(keepAlive: true)
TaskPool usageReadPool(Ref ref, String source) => TaskPool(1);

@Riverpod(retry: _noRetry)
Future<SyncPeer> usageHistoryPeer(Ref ref, String source) async {
  final peer = await ref.watch(
    instanceSyncProvider.selectAsync(
      (settings) =>
          settings.peers.where((p) => p.address == source).firstOrNull,
    ),
  );
  if (peer == null) throw StateError('Usage history peer is no longer paired');
  return peer;
}

Stream<T> _report<T>(
  Ref ref,
  String? source, {
  required Stream<T> Function(UsageDatabase) local,
  required Map<String, Object?> request,
  required T Function(String) decode,
}) {
  if (source == null) return local(ref.watch(usageDatabaseProvider));
  return _peerReport(ref, source, jsonEncode(request), decode);
}

Stream<T> _peerReport<T>(
  Ref ref,
  String source,
  String request,
  T Function(String) decode,
) {
  final destination = ref.watch(usageHistoryPeerProvider(source).future);
  final pool = ref.watch(usageReadPoolProvider(source));
  return (() async* {
    final peer = await destination;
    if (!ref.mounted) return;
    final page = await pool.run(() async {
      if (!ref.mounted) return null;
      return queryPeerUsage(peer, request);
    });
    if (ref.mounted && page != null) yield decode(page);
  })();
}

@Riverpod(retry: _noRetry)
Stream<UsageOverview> usageOverview(Ref ref, String? source) => _report(
  ref,
  source,
  local: (db) => db.bounds().map(
    (bounds) => (bounds: bounds, legacyApps: null, domainChart: true),
  ),
  request: {
    'report': 'bounds',
    'capabilities': true,
    ...usagePageFields(initialUsagePage),
  },
  decode: decodeUsageOverview,
);

@Riverpod(retry: _noRetry)
Stream<List<UsageLine>> legacyUsagePage(
  Ref ref,
  String source,
  UsagePageQuery query,
) => _peerReport(ref, source, encodeUsageQuery(query), decodeUsagePage);

@Riverpod(retry: _noRetry)
Stream<List<UsageBin>> usageChart(
  Ref ref,
  String? source,
  UsageTile tile,
  String? app,
  String search, {
  String? domain,
  int count = usageTileBinCount,
}) => _report(
  ref,
  source,
  local: (db) => db.chart(tile, app, search, domain: domain, count: count),
  request: {
    'report': 'chart',
    'start': tile.start,
    'step': tile.step,
    'app': app,
    'search': search,
    'domain': ?domain,
    if (count != usageTileBinCount) 'count': count,
  },
  decode: (raw) {
    final bins = jsonDecode(raw) as List;
    if (bins.length != count &&
        !(count == 1 && bins.length == usageTileBinCount)) {
      throw const FormatException('Invalid usage chart');
    }
    return [
      for (final b in bins.take(count)) (up: b[0] as int, down: b[1] as int),
    ];
  },
);

@Riverpod(retry: _noRetry)
Stream<List<UsageGroup>> usageGroups(
  Ref ref,
  String? source,
  UsageScope scope,
  bool byApp,
  UsageSort sort,
  int page,
) => _report(
  ref,
  source,
  local: (db) => db.groups(scope, byApp: byApp, sort: sort, page: page),
  request: {
    'report': 'groups',
    ...usageScopeFields(scope),
    'byApp': byApp,
    'sort': sort.name,
    'page': page,
  },
  decode: (raw) {
    final rows = jsonDecode(raw) as List;
    if (rows.length > usagePageSize + 1) {
      throw const FormatException('Invalid usage groups');
    }
    return [
      for (final r in rows)
        (
          name: r[0] as String,
          up: r[1] as int,
          down: r[2] as int,
          count: r[3] as int,
        ),
    ];
  },
);

@Riverpod(retry: _noRetry)
Stream<List<UsageLine>> usageDomainConnections(
  Ref ref,
  String? source,
  UsageScope scope,
  String domain,
  int page,
) => _report(
  ref,
  source,
  local: (db) => db.domainConnections(scope, domain, page),
  request: {
    'report': 'connections',
    ...usageScopeFields(scope),
    'domain': domain,
    'page': page,
  },
  decode: decodeUsagePage,
);
