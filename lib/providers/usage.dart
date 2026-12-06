import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'generated/usage.g.dart';

@Riverpod(keepAlive: true)
UsageDatabase usageDatabase(Ref ref) {
  final db = UsageDatabase();
  ref.onDispose(() => unawaited(db.close()));
  return db;
}

@riverpod
Stream<({int used, int limit})> usageMeter(Ref ref) =>
    ref.watch(usageImporterProvider).meter;

@riverpod
Stream<List<UsageLine>> usageHistory(
  Ref ref, {
  required bool byApp,
  required DateTime? day,
  required String search,
  required int page,
  String? process,
}) => ref
    .watch(usageDatabaseProvider)
    .history(
      byApp: byApp,
      day: day,
      search: search,
      page: page,
      process: process,
    );

@Riverpod(keepAlive: true)
UsageImporter usageImporter(Ref ref) {
  final importer = UsageImporter(
    ref.watch(usageDatabaseProvider),
    () => ref.read(coreHandlerProvider),
    () => ref.read(coreStatusProvider) == CoreStatus.connected,
  );
  ref.onDispose(importer.dispose);
  return importer;
}

class UsageImporter {
  UsageImporter(this.database, this._core, this._connected);
  final UsageDatabase database;
  final CoreController Function() _core;
  final bool Function() _connected;
  final _quotaTasks = SerialTaskScheduler();
  final _updates = StreamController<({int used, int limit})>.broadcast();
  ({int used, int limit})? _latest;
  Timer? _timer;
  Future<void>? _pending;
  bool _running = false;
  int _generation = 0;

  Stream<({int used, int limit})> get meter => Stream.multi((listener) {
    final sub = _updates.stream.listen(
      listener.addSync,
      onDone: listener.closeSync,
    );
    if (_latest case final latest?) listener.add(latest);
    listener.onCancel = sub.cancel;
  });

  ({int used, int limit}) _publish(Map<String, dynamic> data) {
    final next = (used: data['used'] as int, limit: data['limit'] as int);
    if (_latest != next && !_updates.isClosed) {
      _latest = next;
      _updates.add(next);
    }
    return next;
  }

  Future<({int used, int limit})?> readMeter() => _quotaTasks.run(() async {
    if (!_connected()) return _savedMeter();
    final data = await _core().usageQuota();
    return data['pending'] == true ? database.meter().first : _publish(data);
  });

  Future<void> changeQuota({int? limit, bool reset = false}) =>
      _quotaTasks.run(() => _applyQuota(limit: limit, reset: reset));

  Future<void> _applyQuota({int? limit, bool reset = false}) async {
    final core = _core();
    var result = await core.usageQuota(limit: limit, reset: reset);
    if (result['pending'] == true) {
      await drain();
      final old = await database.meter().first;
      result = await core.usageQuota(
        limit: limit,
        reset: reset,
        seed: {'used': old.used, 'limit': old.limit},
      );
    }
    _publish(result);
  }

  Future<void> refreshQuota() async {
    try {
      await _quotaTasks.run(() async {
        if (await _savedMeter() == null && _connected()) await _applyQuota();
      });
    } catch (error) {
      commonPrint.log('usage quota: ${compactError(error)}');
    }
  }

  Future<({int used, int limit})?> _savedMeter() async {
    final snapshot = File(
      p.join(await appPath.homeDirPath, 'usage-quota.json'),
    );
    if (await snapshot.exists()) {
      return _publish(
        jsonDecode(await snapshot.readAsString()) as Map<String, dynamic>,
      );
    }
    return null;
  }

  void start() {
    if (_running) return;
    _running = true;
    unawaited(_tick(++_generation));
  }

  void stop() {
    _running = false;
    _timer?.cancel();
  }

  void dispose() {
    stop();
    unawaited(_updates.close());
  }

  Future<void> _tick(int generation) async {
    try {
      await refreshQuota();
      await drain();
    } catch (error) {
      commonPrint.log('usage history: ${compactError(error)}');
    } finally {
      if (_running && generation == _generation) {
        _timer = Timer(const Duration(seconds: 5), () => _tick(generation));
      }
    }
  }

  Future<void> drain() =>
      _pending ??= _drain().whenComplete(() => _pending = null);

  Future<void> _drain() async {
    final inbox = Directory(p.join(await appPath.homeDirPath, 'usage-inbox'));
    if (!await inbox.exists()) return;
    final files = await inbox
        .list(followLinks: false)
        .where((entry) => entry is File && entry.path.endsWith('.json'))
        .map((e) => e.path)
        .toList();
    files.sort();
    for (var start = 0; start < files.length; start += 32) {
      await database.importFiles(files.skip(start).take(32).toList());
    }
  }
}
