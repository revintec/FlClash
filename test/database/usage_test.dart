import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:fl_clash/database/usage.dart';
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
