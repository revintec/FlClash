import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:fl_clash/database/usage.dart';

const usageSliceMs = 5 * 60 * 1000;

// Half-open ranges in five-minute ticks, matching the recorder's buckets.
typedef UsageRange = ({int start, int end});
typedef UsageScope = ({UsageRange range, String? app, String search});
typedef UsageBin = ({int up, int down});
typedef UsageGroup = ({String name, int up, int down, int count});
typedef UsageTile = ({int start, int step});

enum UsageSort { name, upload, download, total }

const usageTileBars = 48;
// Size of the chart page exchanged with paired Macs.
const usageTileBinCount = 3 * usageTileBars;

extension UsageRangeGeometry on UsageRange {
  int get length => end - start;

  UsageRange window(num left, num width) {
    final size = width.round().clamp(1, length);
    final first = left.round().clamp(start, end - size);
    return (start: first, end: first + size);
  }

  UsageRange get browsingBounds =>
      (start: math.max(0, math.min(start, end - 12)), end: end).aligned;

  UsageRange get recent =>
      (start: math.max(browsingBounds.start, end - 288), end: end).aligned;

  UsageRange fitBars(UsageRange view, int step) {
    return window(
      (view.start / step).round() * step,
      (view.length / step).round() * step,
    );
  }

  UsageRange get aligned {
    final step = _alignment;
    final aligned = (
      start: start ~/ step * step,
      end: ((end + step - 1) ~/ step) * step,
    );
    return aligned._alignment == step ? aligned : aligned.aligned;
  }

  int get _alignment => 1 << ((length - 1) ~/ usageTileBars).bitLength;
}

extension UsageReports on UsageDatabase {
  Stream<UsageRange?> bounds() =>
      customSelect(
        'SELECT (SELECT s.bucket $_counted ORDER BY s.bucket LIMIT 1) AS first, '
        '(SELECT s.bucket $_counted ORDER BY s.bucket DESC LIMIT 1) AS last',
        readsFrom: {usageSlices, usageConnections},
      ).watchSingle().map((r) {
        final first = r.readNullable<int>('first');
        if (first == null) return null;
        return (
          start: first ~/ usageSliceMs,
          end: r.read<int>('last') ~/ usageSliceMs + 1,
        );
      }).distinct();

  Stream<List<UsageBin>> chart(
    UsageTile tile,
    String? app,
    String search, {
    String? domain,
    int count = usageTileBinCount,
  }) {
    final range = (start: tile.start, end: tile.start + count * tile.step);
    return _slices(
      '(s.bucket - ?) / ? AS bin, SUM(s.up) AS sent, SUM(s.down) AS received',
      (range: range, app: app, search: search),
      domain: domain,
      prefix: [
        Variable.withInt(tile.start * usageSliceMs),
        Variable.withInt(tile.step * usageSliceMs),
      ],
      suffix: 'GROUP BY bin',
    ).watch().map((rows) {
      final bins = List<UsageBin>.filled(count, (up: 0, down: 0));
      for (final r in rows) {
        bins[r.read<int>('bin')] = (
          up: r.read<int>('sent'),
          down: r.read<int>('received'),
        );
      }
      return bins;
    });
  }

  Stream<List<UsageGroup>> groups(
    UsageScope scope, {
    required bool byApp,
    required UsageSort sort,
    required int page,
  }) {
    final order = switch (sort) {
      UsageSort.name => '',
      UsageSort.upload => 'sent DESC,',
      UsageSort.download => 'received DESC,',
      UsageSort.total => 'sent + received DESC,',
    };
    return _slices(
      '${byApp ? 'r.app' : _domain} AS name, SUM(s.up) AS sent, SUM(s.down) AS received, '
      'COUNT(DISTINCT s.connection) AS n',
      scope,
      suffix: 'GROUP BY name ORDER BY $order name COLLATE NOCASE, name',
      page: page,
    ).watch().map(
      (rows) => [
        for (final r in rows)
          (
            name: r.read<String>('name'),
            up: r.read<int>('sent'),
            down: r.read<int>('received'),
            count: r.read<int>('n'),
          ),
      ],
    );
  }

  Stream<List<UsageLine>> domainConnections(
    UsageScope scope,
    String domain,
    int page,
  ) => _slices(
    'r.*, SUM(s.up) AS sent, SUM(s.down) AS received, 1 AS connections_count',
    scope,
    domain: domain,
    suffix: 'GROUP BY r.id ORDER BY r.started DESC, r.id',
    page: page,
  ).watch().map((rows) => [for (final r in rows) readUsageLine(r)]);

  static const _counted =
      'FROM usage_slices s JOIN usage_connections r ON r.id = s.connection WHERE r.auxiliary = 0';
  static const _domain = "lower(rtrim(r.host, '.'))";

  Selectable<QueryRow> _slices(
    String columns,
    UsageScope scope, {
    List<Variable> prefix = const [],
    String? domain,
    required String suffix,
    int? page,
  }) => customSelect(
    'SELECT $columns $_counted AND s.bucket >= ? AND s.bucket < ? '
    '${scope.app == null ? '' : 'AND r.app = ? '}'
    '${domain == null ? '' : 'AND $_domain = ? '}'
    '${scope.search.isEmpty ? '' : "AND instr(lower(r.app || ' ' || r.host || ' ' || r.profile || ' ' || r.outbound || ' ' || r.source),lower(?)) > 0 "}'
    '$suffix ${page == null ? '' : 'LIMIT ? OFFSET ?'}',
    variables: [
      ...prefix,
      Variable.withInt(scope.range.start * usageSliceMs),
      Variable.withInt(scope.range.end * usageSliceMs),
      if (scope.app case final app?) Variable.withString(app),
      if (domain != null) Variable.withString(domain),
      if (scope.search.isNotEmpty) Variable.withString(scope.search),
      if (page != null) ...[
        Variable.withInt(usagePageSize + 1),
        Variable.withInt(page * usagePageSize),
      ],
    ],
    readsFrom: {usageSlices, usageConnections},
  );
}
