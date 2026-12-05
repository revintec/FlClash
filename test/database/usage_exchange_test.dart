import 'dart:async';
import 'dart:convert';

import 'package:drift/native.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/database/usage_exchange.dart';
import 'package:fl_clash/providers/instance_sync.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'the receiver serves only the selected page from its own history',
    () async {
      const channel = MethodChannel('flclash/instance-sync');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (_) async => null);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final db = UsageDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final scope = ProviderContainer(
        overrides: [usageDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(scope.dispose);
      final day = DateTime(2026, 2, 5);
      await db.store([
        for (var i = 0; i < usagePageSize + 2; i++)
          {
            'id': '$i',
            'start': day.millisecondsSinceEpoch + i,
            'at': day.millisecondsSinceEpoch + i,
            'app': 'Browser',
            'host': 'host$i.example',
            'source': '127.0.0.1',
            'port': 443,
            'network': 'tcp',
            'outbound': 'node',
            'rule': 'MATCH',
            'profile': 'Home',
            'proxied': true,
            'up': i,
            'down': 1024,
            'closed': true,
          },
      ]);
      await scope.read(instanceSyncProvider.future);
      final query = encodeUsageQuery((
        byApp: false,
        day: day,
        search: 'example',
        page: 1,
        process: 'Browser',
      ));
      final response = Completer<ByteData?>();
      await messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall('readUsage', query)),
        response.complete,
      );
      final rows = decodeUsagePage(
        channel.codec.decodeEnvelope((await response.future)!) as String,
      );
      expect(rows.map((row) => row.host), ['host1.example', 'host0.example']);
      expect(
        (rows.first.up, rows.first.down, rows.first.profile),
        (1, 1024, 'Home'),
      );
    },
  );

  test('a remote query accepts a calendar date and bounded filters only', () {
    final valid = {'byApp': true, 'day': '2026-01-10', 'page': 0, 'search': ''};
    expect(decodeUsageQuery(jsonEncode(valid)).day, DateTime(2026, 1, 10));
    for (final edit in [
      {'page': -1},
      {'page': 1000001},
      {'day': '2026-02-31'},
      {'byApp': 'yes'},
      {'search': 'x' * 513},
      {'process': false},
    ]) {
      expect(
        () => decodeUsageQuery(jsonEncode({...valid, ...edit})),
        throwsFormatException,
      );
    }
    expect(
      () => decodeUsagePage(jsonEncode(List.filled(usagePageSize + 2, {}))),
      throwsFormatException,
    );
  });
}
