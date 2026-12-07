import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/database/usage_report.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _record(
  String id,
  DateTime at, {
  int up = 0,
  int down = 0,
  bool direct = false,
  bool auxiliary = false,
  bool closed = false,
}) => {
  'id': id,
  'start': DateTime(2026, 1, 1).millisecondsSinceEpoch,
  'at': at.millisecondsSinceEpoch,
  'app': 'Example',
  'host': 'example.net',
  'source': '127.0.0.1',
  'port': 443,
  'network': 'tcp',
  'outbound': direct ? 'DIRECT' : 'Node',
  'rule': 'MATCH',
  'profile': 'Office',
  'proxied': !direct,
  'auxiliary': auxiliary,
  'up': up,
  'down': down,
  'closed': closed,
};

void main() {
  test(
    'chart, sorted domains and app drill-down count the same deltas in a half-open window',
    () async {
      final db = UsageDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final first = DateTime(2026, 1, 5).millisecondsSinceEpoch ~/ usageSliceMs;
      DateTime at(int n) =>
          DateTime.fromMillisecondsSinceEpoch((first + n) * usageSliceMs);
      final scope = (
        range: (start: first + 1, end: first + 3),
        app: null,
        search: '',
      );
      await db.store([
        {..._record('a', at(0), up: 100, down: 40), 'host': 'Mixed.TEST.'},
        {..._record('a', at(1), up: 108, down: 60), 'host': 'Mixed.TEST.'},
        {..._record('a', at(2), up: 120, down: 75), 'host': 'Mixed.TEST.'},
        {..._record('a', at(3), up: 500, down: 900), 'host': 'Mixed.TEST.'},
        {
          ..._record('b', at(1), up: 1, down: 80),
          'app': 'Reader',
          'host': 'mixed.test',
        },
        {
          ..._record('c', at(1), up: 54, down: 1),
          'app': '',
          'host': 'zeta.test',
        },
        {..._record('d', at(1), down: 51), 'host': 'gamma.test'},
        _record('internal', at(1), down: 5000, auxiliary: true),
        _record('later-internal', at(10), down: 5000, auxiliary: true),
      ]);
      expect(await db.bounds().first, (start: first, end: first + 4));
      final bins = await db.chart((start: first, step: 1), null, '').first;
      expect(bins.take(5), [
        (up: 100, down: 40),
        (up: 63, down: 152),
        (up: 12, down: 15),
        (up: 380, down: 825),
        (up: 0, down: 0),
      ]);
      for (final (sort, names) in [
        (UsageSort.name, ['gamma.test', 'mixed.test', 'zeta.test']),
        (UsageSort.upload, ['zeta.test', 'mixed.test', 'gamma.test']),
        (UsageSort.download, ['mixed.test', 'gamma.test', 'zeta.test']),
        (UsageSort.total, ['mixed.test', 'zeta.test', 'gamma.test']),
      ]) {
        final groups = await db
            .groups(scope, byApp: false, sort: sort, page: 0)
            .first;
        expect(groups.map((g) => g.name), names);
        expect(groups.singleWhere((g) => g.name == 'mixed.test'), (
          name: 'mixed.test',
          up: 21,
          down: 115,
          count: 2,
        ));
      }
      final apps = await db
          .groups(scope, byApp: true, sort: UsageSort.name, page: 0)
          .first;
      expect(apps.map((g) => (g.name, g.count)), [
        ('', 1),
        ('Example', 2),
        ('Reader', 1),
      ]);
      final filtered = (range: scope.range, app: 'Example', search: 'mixed');
      final records = await db
          .domainConnections(filtered, 'mixed.test', 0)
          .first;
      expect((records.single.up, records.single.down), (20, 35));
      final groupedBins = await db
          .chart((start: first + 1, step: 2), 'Example', 'mixed')
          .first;
      expect(groupedBins.first, (up: 20, down: 35));
      final tile = (start: first + 1, step: 2);
      expect(await db.chart(tile, null, '', count: 1).first, [
        (up: 75, down: 167),
      ]);
      expect(
        await db.chart(tile, null, '', domain: 'mixed.test', count: 1).first,
        [(up: 21, down: 115)],
      );
      expect(
        await db
            .chart(tile, 'Example', '', domain: 'mixed.test', count: 1)
            .first,
        [(up: 20, down: 35)],
      );
    },
  );

  test(
    'pages are cut after grouping and sorting across all matching domains',
    () async {
      final db = UsageDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final date = DateTime(2026, 1, 1);
      final tick = date.millisecondsSinceEpoch ~/ usageSliceMs;
      await db.store([
        for (var i = 0; i < usagePageSize + 3; i++)
          {..._record('connection$i', date, down: i), 'host': 'host$i.test'},
      ]);
      final scope = (
        range: (start: tick, end: tick + 1),
        app: null,
        search: '',
      );
      final first = await db
          .groups(scope, byApp: false, sort: UsageSort.download, page: 0)
          .first;
      final next = await db
          .groups(scope, byApp: false, sort: UsageSort.download, page: 1)
          .first;
      expect(first.length, usagePageSize + 1);
      expect(first.last, next.first);
      expect(next.map((g) => g.down), [2, 1, 0]);
    },
  );

  test(
    'usage survives restart and replay; resetting the meter preserves daily history',
    () async {
      final dir = await Directory.systemTemp.createTemp('usage-test-');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/usage.sqlite');
      var db = UsageDatabase(NativeDatabase(file));
      final day = DateTime(2026, 1, 1);
      final tomorrow = DateTime(2026, 1, 2);
      final first = _record('a', day, up: 4, down: 7);
      await db.store([
        first,
        _record('b', day, down: 90, direct: true),
        _record('hop', day, down: 10, auxiliary: true),
        _record('hop', day, down: 20, auxiliary: true),
      ]);
      await db.setLimit(256);
      expect(await db.meter().first, (used: 11, limit: 256));
      await db.resetMeter();
      await db.close();
      db = UsageDatabase(NativeDatabase(file));
      addTearDown(db.close);
      final finalRow = _record('a', tomorrow, up: 8, down: 17, closed: true);
      await db.store([finalRow, finalRow, first]);
      expect(await db.meter().first, (used: 14, limit: 256));
      final totals = await db
          .history(byApp: true, day: null, search: '', page: 0)
          .first;
      expect(
        (totals.single.count, totals.single.up, totals.single.down),
        (2, 8, 107),
      );
      final log = await db
          .history(byApp: false, day: tomorrow, search: 'Office', page: 0)
          .first;
      expect(
        (log.single.up, log.single.down, log.single.closed, log.single.host),
        (4, 10, true, 'example.net'),
      );
      final earlier = await db
          .history(byApp: true, day: day, search: '', page: 0)
          .first;
      expect(earlier.single.down, 97);
      final connections = await db
          .history(byApp: false, day: day, search: '', page: 0)
          .first;
      expect(connections.singleWhere((line) => line.auxiliary).down, 20);
    },
  );

  test(
    'a committed inbox can be delivered twice without inflating usage',
    () async {
      final dir = await Directory.systemTemp.createTemp('usage-replay-');
      addTearDown(() => dir.delete(recursive: true));
      final db = UsageDatabase(
        NativeDatabase(File('${dir.path}/usage.sqlite')),
      );
      addTearDown(db.close);
      final batch = File('${dir.path}/batch.json');
      for (var n = 0; n < 2; n++) {
        await batch.writeAsString(
          jsonEncode([
            _record('short', DateTime.now(), down: 30, closed: true),
          ]),
        );
        expect(await db.importFiles([batch.path]), 1);
        expect(await batch.exists(), false);
      }
      expect(await db.meter().first, (used: 30, limit: 0));
    },
  );
}
