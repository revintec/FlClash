import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:fl_clash/common/path.dart';
import 'package:path/path.dart' as p;

part 'generated/usage.g.dart';

typedef UsageLine = ({
  String app,
  String host,
  String source,
  int port,
  String network,
  String outbound,
  String rule,
  String profile,
  String failure,
  int start,
  int seen,
  int up,
  int down,
  int count,
  bool closed,
  bool proxied,
  bool auxiliary,
});

const usagePageSize = 50;

@DriftDatabase(include: {'usage.drift'})
class UsageDatabase extends _$UsageDatabase {
  UsageDatabase([QueryExecutor? executor])
    : super(
        executor ??
            LazyDatabase(() async {
              final path = p.join(await appPath.homeDirPath, 'usage.sqlite');
              return NativeDatabase.createInBackground(File(path));
            }),
      );

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await customStatement('INSERT INTO usage_meter (id) VALUES (1)');
    },
  );

  Stream<({int used, int limit})> meter() => select(usageMeter)
      .watchSingle()
      .map((row) => (used: row.total - row.baseline, limit: row.quota));

  Future<void> setLimit(int bytes) async {
    if (bytes < 0) throw ArgumentError.value(bytes);
    await update(usageMeter).write(UsageMeterCompanion(quota: Value(bytes)));
  }

  Future<void> resetMeter() => customUpdate(
    'UPDATE usage_meter SET baseline = total WHERE id = 1',
    updates: {usageMeter},
  );

  Future<int> importFiles(List<String> paths) async {
    if (paths.isEmpty) return 0;
    return computeWithDatabase(
      connect: UsageDatabase.new,
      computation: (db) async {
        final files = paths.map(File.new).toList();
        await db.transaction(() async {
          for (final file in files) {
            final rows = jsonDecode(await file.readAsString()) as List<dynamic>;
            await db.store(rows.cast<Map<String, dynamic>>());
          }
        });
        for (final file in files) {
          await file.delete();
        }
        return files.length;
      },
    );
  }

  Future<void> store(List<Map<String, dynamic>> rows) async {
    await batch((batch) {
      for (final r in rows) {
        batch.customStatement(
          'INSERT INTO usage_connections '
          '(id,started,seen,app,host,source,port,network,outbound,rule,profile,proxied,auxiliary,up,down,closed,failure) '
          'VALUES(?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?,?) ON CONFLICT(id) DO UPDATE SET '
          'seen = MAX(seen,excluded.seen), up = MAX(up,excluded.up), down = MAX(down,excluded.down), '
          'closed = MAX(closed,excluded.closed) '
          'WHERE excluded.seen > seen OR excluded.up > up OR excluded.down > down OR excluded.closed > closed',
          [
            r['id'],
            r['start'],
            r['at'],
            r['app'],
            r['host'],
            r['source'],
            r['port'],
            r['network'],
            r['outbound'],
            r['rule'],
            r['profile'],
            r['proxied'] == true ? 1 : 0,
            r['auxiliary'] == true ? 1 : 0,
            r['up'],
            r['down'],
            r['closed'] == true ? 1 : 0,
            r['failure'] ?? '',
          ],
        );
      }
    });
    markTablesUpdated({usageConnections, usageSlices, usageMeter, usageApps});
  }

  Stream<List<UsageLine>> history({
    required bool byApp,
    required DateTime? day,
    required String search,
    required int page,
    String? process,
  }) {
    final where = <String>[];
    final args = <Variable>[];
    if (day != null) {
      where.add('s.bucket >= ? AND s.bucket < ?');
      args.addAll([
        Variable.withInt(day.millisecondsSinceEpoch),
        Variable.withInt(
          DateTime(day.year, day.month, day.day + 1).millisecondsSinceEpoch,
        ),
      ]);
    }
    if (process != null) {
      where.add('r.app = ?');
      args.add(Variable.withString(process));
    }
    if (search.isNotEmpty) {
      where.add(
        "instr(lower(r.app || ' ' || r.host || ' ' || r.profile || ' ' || r.outbound || ' ' || r.source),lower(?)) > 0",
      );
      args.add(Variable.withString(search));
    }
    final up = day == null ? 'r.up' : 's.up';
    final down = day == null ? 'r.down' : 's.down';
    final summary = byApp && day == null && where.isEmpty;
    if (byApp || process != null) where.add('r.auxiliary = 0');
    final clause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final sql = summary
        ? 'SELECT app, sent, received, connections_count FROM usage_apps ORDER BY sent + received DESC, app'
        : !byApp && day == null
        ? 'SELECT r.*, r.up AS sent, r.down AS received, 1 AS connections_count FROM usage_connections r $clause ORDER BY r.started DESC, r.id'
        : 'SELECT ${byApp ? 'r.app' : 'r.*'}, SUM($up) AS sent, SUM($down) AS received, '
              'COUNT(DISTINCT r.id) AS connections_count FROM usage_connections r '
              '${day == null ? '' : 'JOIN usage_slices s ON s.connection = r.id'} '
              '$clause GROUP BY ${byApp ? 'r.app' : 'r.id'} '
              'ORDER BY ${byApp ? 'sent + received DESC, r.app' : 'r.started DESC, r.id'}';
    final query = customSelect(
      '$sql LIMIT ? OFFSET ?',
      variables: [
        ...args,
        Variable.withInt(usagePageSize + 1),
        Variable.withInt(page * usagePageSize),
      ],
      readsFrom: summary
          ? {usageApps}
          : {usageConnections, if (day != null) usageSlices},
    );
    return query.watch().map(
      (rows) => [
        for (final r in rows)
          (
            app: r.read<String>('app'),
            host: byApp ? '' : r.read<String>('host'),
            source: byApp ? '' : r.read<String>('source'),
            port: byApp ? 0 : r.read<int>('port'),
            network: byApp ? '' : r.read<String>('network'),
            outbound: byApp ? '' : r.read<String>('outbound'),
            rule: byApp ? '' : r.read<String>('rule'),
            profile: byApp ? '' : r.read<String>('profile'),
            failure: byApp ? '' : r.read<String>('failure'),
            start: byApp ? 0 : r.read<int>('started'),
            seen: byApp ? 0 : r.read<int>('seen'),
            up: r.read<int>('sent'),
            down: r.read<int>('received'),
            count: r.read<int>('connections_count'),
            closed: !byApp && r.read<int>('closed') != 0,
            proxied: !byApp && r.read<int>('proxied') != 0,
            auxiliary: !byApp && r.read<int>('auxiliary') != 0,
          ),
      ],
    );
  }
}
