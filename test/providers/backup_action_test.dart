import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:drift/native.dart';
import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/core/controller.dart';
import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/database/database.dart';
import 'package:fl_clash/database/usage.dart';
import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/action.dart';
import 'package:fl_clash/providers/app.dart';
import 'package:fl_clash/providers/config.dart';
import 'package:fl_clash/providers/core.dart';
import 'package:fl_clash/providers/usage.dart';
import 'package:fl_clash/providers/state.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:riverpod/riverpod.dart';

import '../helpers/app_paths.dart';
import '../helpers/preferences.dart';

Profile _profile(int id, String label) =>
    Profile(id: id, label: label, autoUpdateDuration: Duration.zero);

class _QuotaCore extends Fake implements CoreHandlerInterface {
  int limit = 20;
  int used = 12;

  @override
  Future<Map<String, dynamic>> usageQuota({
    int? limit,
    int? warning,
    bool reset = false,
    Map<String, int>? seed,
  }) async {
    if (reset) used = 0;
    expect(seed, isNull);
    this.limit = limit ?? this.limit;
    return {'limit': this.limit, 'used': used};
  }
}

class _SyncSetup extends SetupAction {
  bool accept = true;
  Map<String, String>? appliedSelection;

  @override
  Future<bool> applyProfile({
    bool silence = false,
    bool force = false,
    Future<void> Function()? preloadInvoke,
  }) async {
    appliedSelection = ref.read(selectedMapProvider);
    return accept;
  }

  @override
  Future<bool> setRunning(bool running, {bool initialize = false}) async {
    ref.read(runTimeProvider.notifier).value = running ? 0 : null;
    return true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Database testDatabase;
  late Directory home;

  setUpAll(() async {
    await mockPreferences({'version': 1});
    loadAppLocalizations(const Locale('en'));
    home = Directory.systemTemp.createTempSync('flclash-backup-action-');
    await useAppPaths(home);
  });

  tearDownAll(() {
    if (home.existsSync()) home.deleteSync(recursive: true);
  });

  setUp(() {
    testDatabase = Database(NativeDatabase.memory());
    database = testDatabase;
  });

  tearDown(() async {
    await testDatabase.close();
  });

  // AppStateManager's listen keeps the settings alive while a restore awaits.
  ProviderContainer buildContainer() {
    final container = ProviderContainer()..listen(configProvider, (_, _) {});
    addTearDown(container.dispose);
    return container;
  }

  BackupAction actionOf(ProviderContainer container) =>
      container.read(backupActionProvider.notifier);

  Map<String, Object?> configMapOf(ProviderContainer container) =>
      jsonDecode(jsonEncode(container.read(configProvider).toJson()))
          as Map<String, Object?>;

  group('backup and restore round trip', () {
    late Directory kept;

    setUp(() {
      kept = Directory.systemTemp.createTempSync('flclash-backup-kept-');
      addTearDown(() => kept.deleteSync(recursive: true));
    });

    Set<String> workDirs() => home
        .listSync()
        .map((entity) => basename(entity.path))
        .where((name) => name.startsWith('backup'))
        .toSet();

    Future<String> backupToKept(BackupAction action) async {
      final keptPath = join(kept.path, 'kept.zip');
      final delivered = await action.backup((archivePath) async {
        File(archivePath).copySync(keptPath);
        return true;
      });
      expect(delivered, isTrue);
      return keptPath;
    }

    test(
      'a preview reads live usage or the saved offline reading without changing either',
      () async {
        final quota = _QuotaCore();
        final db = UsageDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        var connected = true;
        final importer = UsageImporter(
          db,
          () => CoreController.scoped(quota),
          () => connected,
        );
        addTearDown(importer.dispose);
        final file = File(join(home.path, 'usage-quota.json'));
        await file.writeAsString('{"used":5,"limit":15}');
        expect(await importer.readMeter(), (used: 12, warning: 0, limit: 20));
        expect((quota.used, quota.limit), (12, 20));
        connected = false;
        expect(await importer.readMeter(), (used: 5, warning: 0, limit: 15));
        await file.delete();
        expect(await importer.readMeter(), isNull);
      },
    );

    test(
      'a push replaces profiles and applies selections before confirming runtime',
      () async {
        final quotaFile = File(join(home.path, 'usage-quota.json'));
        await quotaFile.writeAsString('{"used":88,"limit":10,"blocked":true}');
        addTearDown(quotaFile.delete);
        const sourceReading = SubscriptionInfo(upload: 1234, total: 99123);
        const targetReading = SubscriptionInfo(download: 321, total: 99123);
        final source = buildContainer();
        source.read(networkSettingProvider.notifier).value = const NetworkProps(
          blockLocalDestinations: true,
          systemProxy: false,
        );
        source
            .read(patchClashConfigProvider.notifier)
            .update((p) => p.copyWith(mixedPort: 8071));
        source.read(currentProfileIdProvider.notifier).value = 7;
        source.read(runTimeProvider.notifier).value = 1;
        await testDatabase.profilesDao.putAll([
          _profile(7, 'Source')
              .copyWith(
                selectedMap: {'group': 'chosen'},
                subscriptionInfo: sourceReading,
              )
              .toCompanion(),
        ]);
        await testDatabase.iconRecordsDao.put('sender-only-icon');
        await testDatabase.customStatement(
          "INSERT INTO ip_qualities VALUES ('192.0.2.2', '{}', 1)",
        );
        final path = join(kept.path, 'sync.zip');
        await actionOf(source).sendSnapshot((archive) async {
          await File(archive).copy(path);
          return true;
        });
        final zip = ZipDecoder().decodeBytes(await File(path).readAsBytes());
        final config =
            jsonDecode(utf8.decode(zip.findFile(configJsonName)!.content))
                as Map;
        expect(config.keys, isNot(contains('usageLimit')));
        expect(config.keys, isNot(contains('used')));
        expect(
          zip.files.map((f) => f.name),
          unorderedEquals([backupDatabaseName, configJsonName]),
        );
        final dbFile = File(join(kept.path, 'inspection.sqlite'));
        await dbFile.writeAsBytes(zip.findFile(backupDatabaseName)!.content);
        final archived = Database(NativeDatabase(dbFile));
        try {
          expect(
            (await archived.profilesDao.query().get()).single.subscriptionInfo,
            isNull,
          );
          expect(await archived.select(archived.iconRecords).get(), isEmpty);
          expect(await archived.select(archived.ipQualities).get(), isEmpty);
        } finally {
          await archived.close();
        }
        expect(
          (await testDatabase.profilesDao.query().get())
              .single
              .subscriptionInfo,
          sourceReading,
        );
        await testDatabase.deleteProfile(7);
        await testDatabase.profilesDao.putAll([
          _profile(
            7,
            'Target',
          ).copyWith(subscriptionInfo: targetReading).toCompanion(),
          _profile(9, 'Only on target').toCompanion(),
        ]);
        final quota = _QuotaCore();
        final target = ProviderContainer(
          overrides: [
            setupActionProvider.overrideWith(_SyncSetup.new),
            coreHandlerProvider.overrideWithValue(CoreController.scoped(quota)),
          ],
        );
        addTearDown(target.dispose);
        target.listen(configProvider, (_, _) {});
        target.read(initProvider.notifier).value = true;
        final setup = target.read(setupActionProvider.notifier) as _SyncSetup;
        setup.accept = false;
        expect(
          await actionOf(
            target,
          ).receiveSnapshot(path, (limit: 10, reset: true)),
          SyncSnapshotResult.failed,
        );
        expect(target.read(isStartProvider), isFalse);
        expect((quota.used, quota.limit), (12, 20));
        quota.limit = 15;
        setup.accept = true;
        expect(
          await actionOf(
            target,
          ).receiveSnapshot(path, (limit: null, reset: false)),
          SyncSnapshotResult.applied,
        );
        expect(
          target.read(networkSettingProvider).blockLocalDestinations,
          isTrue,
        );
        expect(target.read(isStartProvider), isTrue);
        expect(setup.appliedSelection, {'group': 'chosen'});
        expect(target.read(networkSettingProvider).systemProxy, isFalse);
        expect(target.read(patchClashConfigProvider).mixedPort, 8071);
        expect((quota.used, quota.limit), (12, 15));
        expect(
          (await testDatabase.profilesDao.query().get())
              .single
              .subscriptionInfo,
          targetReading,
        );
        expect(target.read(currentProfileIdProvider), 7);
        expect(
          (await testDatabase.profilesDao.query().get()).map((p) => p.id),
          [7],
        );
        await quotaFile.writeAsString('{"used":99,"limit":0}');
        await actionOf(source).sendSnapshot((archive) async {
          expect(
            await actionOf(
              target,
            ).receiveSnapshot(archive, (limit: 0, reset: false)),
            SyncSnapshotResult.applied,
          );
          return true;
        });
        expect(await target.read(usageImporterProvider).meter.first, (
          used: 12,
          warning: 0,
          limit: 0,
        ));
        expect(
          await actionOf(
            target,
          ).receiveSnapshot(path, (limit: null, reset: true)),
          SyncSnapshotResult.applied,
        );
        expect((quota.used, quota.limit), (0, 0));
      },
    );

    test(
      'an unsafe snapshot rejects an explicit reset and limit before applying anything',
      () async {
        final snapshotDb = join(kept.path, backupDatabaseName);
        await testDatabase.profilesDao.putAll([
          _profile(7, 'Sender').toCompanion(),
        ]);
        await testDatabase.customStatement('VACUUM INTO ?', [snapshotDb]);
        await testDatabase.profilesDao.putAll([
          _profile(7, 'Receiver').toCompanion(),
        ]);
        final file = File(await appPath.getProfilePath('7'))
          ..createSync(recursive: true)
          ..writeAsStringSync('receiver profile');
        final target = ProviderContainer(
          overrides: [setupActionProvider.overrideWith(_SyncSetup.new)],
        );
        addTearDown(target.dispose);
        target.listen(configProvider, (_, _) {});
        target.read(initProvider.notifier).value = true;
        target.read(runTimeProvider.notifier).value = 1;
        target.read(networkSettingProvider.notifier).value = const NetworkProps(
          blockLocalDestinations: true,
        );
        final before = target.read(configProvider);
        final persisted = await preferences.getConfigMap();
        final path = join(kept.path, 'sync.zip');
        const requiredBlock = SyncSnapshotResult.blockLocalDestinationsRequired;
        for (final network in [
          {'blockLocalDestinations': false},
          {'blockLocalDestinations': 'true'},
          <String, Object?>{},
          null,
        ]) {
          await writeBackupArchive(
            archivePath: path,
            configMap: {
              'version': await preferences.getVersion(),
              'instanceSyncVersion': instanceSyncVersion,
              'running': false,
              'networkProps': ?network,
            },
            databaseSnapshotPath: snapshotDb,
            homeDirPath: kept.path,
            entries: [],
          );
          expect(
            await actionOf(
              target,
            ).receiveSnapshot(path, (limit: 10, reset: true)),
            requiredBlock,
            reason: 'networkProps: $network',
          );
          expect(target.read(configProvider), before);
          expect(await preferences.getConfigMap(), persisted);
          expect(target.read(isStartProvider), isTrue);
          expect(
            (target.read(setupActionProvider.notifier) as _SyncSetup)
                .appliedSelection,
            isNull,
          );
          expect(
            (await testDatabase.profilesDao.query().get()).single.label,
            'Receiver',
          );
          expect(file.readAsStringSync(), 'receiver profile');
        }
      },
    );

    test(
      'quota instructions distinguish unchanged from unlimited and reject malformed resets',
      () {
        expect(decodeSyncQuotaChange('{"reset":true,"limit":null}'), (
          reset: true,
          limit: null,
        ));
        expect(decodeSyncQuotaChange('{"reset":false,"limit":0}'), (
          reset: false,
          limit: 0,
        ));
        for (final raw in [
          '{}',
          '{"limit":0}',
          '{"reset":1,"limit":0}',
          '{"reset":true,"limit":-1}',
          '{"reset":true,"limit":1.5}',
        ]) {
          expect(
            () => decodeSyncQuotaChange(raw),
            throwsA(isA<BackupException>()),
          );
        }
      },
    );

    test('an empty snapshot clears receiver-only rows and icon sets', () async {
      final container = buildContainer();
      await testDatabase.profilesDao.putAll([
        _profile(1, 'local').toCompanion(),
      ]);
      await testDatabase.iconSetsDao.putAll([
        const IconSet(id: 1, name: 'local').toCompanion(),
      ]);
      await actionOf(container).applyRestore(
        MigrationData(configMap: configMapOf(container)),
        RestoreOption.all,
        mirror: true,
      );
      expect(await testDatabase.profilesDao.query().get(), isEmpty);
      expect(await testDatabase.iconSetsDao.query().get(), isEmpty);
    });

    test('restores the rows, files and settings a backup carries', () async {
      await testDatabase.profilesDao.putAll([
        _profile(1, 'Backed up').toCompanion(0),
      ]);
      final profileFile = File(await appPath.getProfilePath('1'))
        ..createSync(recursive: true)
        ..writeAsStringSync('proxies: []');
      final source = buildContainer();
      source.read(excludeSSIDsProvider.notifier).value = ['home-wifi'];
      final archivePath = await backupToKept(actionOf(source));

      await testDatabase.delete(testDatabase.profiles).go();
      profileFile.deleteSync();
      final target = buildContainer();
      final restored = await actionOf(
        target,
      ).restore(RestoreOption.all, (_) async => archivePath);

      expect(restored, isTrue);
      final stored = await testDatabase.profilesDao.query().get();
      expect(stored.map((item) => item.label), ['Backed up']);
      expect(profileFile.readAsStringSync(), 'proxies: []');
      expect(target.read(excludeSSIDsProvider), ['home-wifi']);
      expect(workDirs(), isEmpty);
    });

    test('brings back the attachments of local modules and cleans the '
        'rest', () async {
      final module = MitmModule(
        id: 9,
        name: 'Mine',
        resources: const {'own.json': 'own.json'},
        lastUpdateTime: DateTime(2026),
      );
      await testDatabase.mitmModulesDao.putAll([module.toCompanion()]);
      File(join(home.path, 'mitm', 'modules', module.fileName))
        ..createSync(recursive: true)
        ..writeAsStringSync('[Map Local]\n^https://a data="own.json"\n');
      final resources = join(home.path, 'mitm', 'resources');
      final own = File(join(resources, 'own.json'))
        ..createSync(recursive: true)
        ..writeAsStringSync('{}');
      final archivePath = await backupToKept(actionOf(buildContainer()));

      own.deleteSync();
      final stale = File(join(resources, 'stale.json'))..writeAsStringSync('');
      final target = buildContainer();
      final restored = await actionOf(
        target,
      ).restore(RestoreOption.all, (_) async => archivePath);

      expect(restored, isTrue);
      expect(own.readAsStringSync(), '{}');
      expect(stale.existsSync(), isFalse);
    });

    test('removes the work directory when delivery fails', () async {
      final container = buildContainer();

      await expectLater(
        actionOf(
          container,
        ).backup((_) async => throw const SocketException('offline')),
        throwsA(isA<SocketException>()),
      );

      expect(workDirs(), isEmpty);
    });

    test('a cancelled fetch changes nothing', () async {
      final container = buildContainer();

      final restored = await actionOf(
        container,
      ).restore(RestoreOption.all, (_) async => null);

      expect(restored, isFalse);
    });

    test('an unreadable archive is reported and changes nothing', () async {
      await testDatabase.profilesDao.putAll([
        _profile(9, 'Pre-existing').toCompanion(0),
      ]);
      final bogus = File(join(kept.path, 'bogus.zip'))
        ..writeAsStringSync('not a zip');
      final container = buildContainer();

      await expectLater(
        actionOf(container).restore(RestoreOption.all, (_) async => bogus.path),
        throwsA(
          isA<MessageException>().having(
            (error) => error.message,
            'message',
            currentAppLocalizations.invalidBackupFile,
          ),
        ),
      );

      final stored = await testDatabase.profilesDao.query().get();
      expect(stored.map((item) => item.label), ['Pre-existing']);
      expect(workDirs(), isEmpty);
    });

    test('removes the staging an earlier version left behind', () async {
      final legacyArchive = File(join(home.path, 'backup.zip'))
        ..writeAsStringSync('stale');
      final legacyStaging = Directory(join(home.path, 'restore'))..createSync();
      final container = buildContainer();

      await actionOf(container).restore(RestoreOption.all, (_) async => null);

      expect(legacyArchive.existsSync(), isFalse);
      expect(legacyStaging.existsSync(), isFalse);
    });
  });

  group('applyRestore writes the database', () {
    test('inserts the profiles the backup carries', () async {
      final container = buildContainer();

      await actionOf(container).applyRestore(
        MigrationData(profiles: [_profile(1, 'From backup')]),
        RestoreOption.onlyProfiles,
      );

      final stored = await testDatabase.profilesDao.query().get();
      expect(stored.map((item) => item.label), ['From backup']);
    });

    test('an override restore drops profiles the backup omits', () async {
      final container = buildContainer();
      await testDatabase.profilesDao.putAll([
        _profile(9, 'Pre-existing').toCompanion(0),
      ]);
      container
          .read(appSettingProvider.notifier)
          .update(
            (state) =>
                state.copyWith(restoreStrategy: RestoreStrategy.override),
          );

      await actionOf(container).applyRestore(
        MigrationData(profiles: [_profile(1, 'From backup')]),
        RestoreOption.onlyProfiles,
      );

      final stored = await testDatabase.profilesDao.query().get();
      expect(stored.map((item) => item.label), ['From backup']);
    });

    test('a compatible restore keeps profiles the backup omits', () async {
      final container = buildContainer();
      await testDatabase.profilesDao.putAll([
        _profile(9, 'Pre-existing').toCompanion(0),
      ]);
      container
          .read(appSettingProvider.notifier)
          .update(
            (state) =>
                state.copyWith(restoreStrategy: RestoreStrategy.compatible),
          );

      await actionOf(container).applyRestore(
        MigrationData(profiles: [_profile(1, 'From backup')]),
        RestoreOption.onlyProfiles,
      );

      final stored = await testDatabase.profilesDao.query().get();
      expect(stored.map((item) => item.label).toSet(), {
        'Pre-existing',
        'From backup',
      });
    });

    test('a restore drops the cache of a provider it replaced', () async {
      const dropped = ClashProvider(
        id: 5,
        label: 'Dropped',
        url: 'https://example.com/dropped.yaml',
      );
      const kept = ClashProvider(id: 6, label: 'Kept');
      await testDatabase.clashProvidersDao.putAll(
        [dropped, kept].map((item) => item.toCompanion()),
      );
      for (final path in [
        await dropped.path,
        await dropped.compiledPath,
        await kept.path,
        await kept.compiledPath,
      ]) {
        File(path).createSync(recursive: true);
      }
      final container = buildContainer();
      container
          .read(appSettingProvider.notifier)
          .update(
            (state) =>
                state.copyWith(restoreStrategy: RestoreStrategy.override),
          );

      await actionOf(container).applyRestore(
        const MigrationData(clashProviders: [kept]),
        RestoreOption.onlyProfiles,
      );

      expect(File(await dropped.path).existsSync(), isFalse);
      expect(File(await dropped.compiledPath).existsSync(), isFalse);
      expect(File(await kept.path).existsSync(), isTrue);
      expect(
        File(await kept.compiledPath).existsSync(),
        isFalse,
        reason: 'the restored source is compiled again on first use',
      );
    });

    test('rows that fail to restore take their files back out', () async {
      final replaced = File(await appPath.getProfilePath('41'))
        ..createSync(recursive: true)
        ..writeAsStringSync('current');
      final added = File(await appPath.getProfilePath('42'));
      final staging = Directory.systemTemp.createTempSync('flclash-staging-');
      addTearDown(() => staging.deleteSync(recursive: true));
      for (final id in [41, 42]) {
        File(BackupEntries.resolve(staging.path, BackupEntries.profile(id)))
          ..createSync(recursive: true)
          ..writeAsStringSync('from backup');
      }
      await testDatabase.customStatement(
        'CREATE TRIGGER refuse_profiles BEFORE INSERT ON profiles '
        "BEGIN SELECT RAISE(ABORT, 'refused'); END",
      );

      await expectLater(
        actionOf(buildContainer()).applyRestore(
          MigrationData(profiles: [_profile(41, 'One'), _profile(42, 'Two')]),
          RestoreOption.onlyProfiles,
          stagingDirPath: staging.path,
        ),
        throwsA(anything),
      );

      expect(replaced.readAsStringSync(), 'current');
      expect(added.existsSync(), isFalse);
    });

    test('a backup carrying only proxy groups still writes them', () async {
      await testDatabase.profiles.put(
        const Profile(id: 7, autoUpdateDuration: Duration.zero).toCompanion(),
      );
      final container = buildContainer();

      await actionOf(container).applyRestore(
        const MigrationData(
          proxyGroups: [
            ProxyGroup(
              id: 1,
              profileId: 7,
              name: 'Selector',
              type: GroupType.Selector,
            ),
          ],
        ),
        RestoreOption.onlyProfiles,
      );

      final stored = await testDatabase.proxyGroupsDao.query(7).get();
      expect(
        stored.map((item) => item.name),
        ['Selector'],
        reason:
            'proxyGroups belongs in the guard that decides whether the batch '
            'runs, not only in the batch body',
      );
    });
  });

  group('applyRestore writes the settings providers', () {
    test('restores every settings provider the config carries', () async {
      final source = buildContainer();
      source
          .read(appSettingProvider.notifier)
          .update((state) => state.copyWith(autoLaunch: true));
      source.read(currentProfileIdProvider.notifier).value = 42;
      source
          .read(patchClashConfigProvider.notifier)
          .update((state) => state.copyWith(mixedPort: 7899));
      final configMap = configMapOf(source);

      final target = buildContainer();
      await actionOf(
        target,
      ).applyRestore(MigrationData(configMap: configMap), RestoreOption.all);

      expect(target.read(currentProfileIdProvider), 42);
      expect(target.read(appSettingProvider).autoLaunch, isTrue);
      expect(target.read(patchClashConfigProvider).mixedPort, 7899);
    });

    test(
      'a backup holding a mixed port of 0 restores the default and says so',
      () async {
        final configMap = configMapOf(buildContainer());
        (configMap['patchClashConfig']! as Map<String, Object?>)['mixed-port'] =
            0;
        final banners = <String>[];
        final print = debugPrint;
        debugPrint = (message, {wrapWidth}) => banners.add(message ?? '');
        addTearDown(() => debugPrint = print);
        final target = buildContainer();
        target
            .read(patchClashConfigProvider.notifier)
            .update((state) => state.copyWith(mixedPort: 7899));

        await actionOf(
          target,
        ).applyRestore(MigrationData(configMap: configMap), RestoreOption.all);

        expect(
          target.read(patchClashConfigProvider).mixedPort,
          defaultMixedPort,
        );
        expect(
          banners,
          contains(
            '[APP] banner: The mixed port cannot be 0, so it was set back to 7890',
          ),
        );
      },
    );

    test('keeps the bound WebDAV account when the backup has none', () async {
      final configMap = configMapOf(buildContainer());
      const dav = DAVProps(uri: 'https://dav.example', user: 'me');
      final target = buildContainer();
      target.read(davSettingProvider.notifier).value = dav;

      await actionOf(
        target,
      ).applyRestore(MigrationData(configMap: configMap), RestoreOption.all);

      expect(target.read(davSettingProvider), dav);
    });

    test('keeps the picked apps when the backup lists none', () async {
      final configMap = configMapOf(buildContainer());
      const picked = AccessControlProps(
        enable: true,
        mode: AccessControlMode.acceptSelected,
        acceptList: ['com.example.browser'],
      );
      final target = buildContainer();
      target
          .read(vpnSettingProvider.notifier)
          .update((state) => state.copyWith(accessControlProps: picked));

      await actionOf(
        target,
      ).applyRestore(MigrationData(configMap: configMap), RestoreOption.all);

      expect(target.read(vpnSettingProvider).accessControlProps, picked);
    });

    test('takes the apps a backup lists from another phone', () async {
      const listed = AccessControlProps(
        enable: true,
        rejectList: ['com.example.bank'],
      );
      final source = buildContainer();
      source
          .read(vpnSettingProvider.notifier)
          .update((state) => state.copyWith(accessControlProps: listed));
      final configMap = configMapOf(source);
      final target = buildContainer();
      target
          .read(vpnSettingProvider.notifier)
          .update(
            (state) => state.copyWith(
              accessControlProps: const AccessControlProps(
                acceptList: ['com.example.browser'],
              ),
            ),
          );

      await actionOf(
        target,
      ).applyRestore(MigrationData(configMap: configMap), RestoreOption.all);

      expect(target.read(vpnSettingProvider).accessControlProps, listed);
    });

    test('leaves the settings untouched for an onlyProfiles restore', () async {
      final source = buildContainer();
      source.read(currentProfileIdProvider.notifier).value = 42;
      final configMap = configMapOf(source);

      final target = buildContainer();
      final before = target.read(currentProfileIdProvider);

      await actionOf(target).applyRestore(
        MigrationData(configMap: configMap, profiles: [_profile(1, 'P')]),
        RestoreOption.onlyProfiles,
      );

      expect(target.read(currentProfileIdProvider), before);
      expect(await testDatabase.profilesDao.query().get(), hasLength(1));
    });

    test('a backup without a config still restores the database', () async {
      final container = buildContainer();
      final before = container.read(currentProfileIdProvider);

      await actionOf(container).applyRestore(
        MigrationData(profiles: [_profile(1, 'P')]),
        RestoreOption.all,
      );

      expect(container.read(currentProfileIdProvider), before);
      expect(await testDatabase.profilesDao.query().get(), hasLength(1));
    });
  });

  group('a config with unreadable values', () {
    test('restores the rest without keeping a dropped profile', () async {
      final container = buildContainer();
      await testDatabase.profilesDao.putAll([
        _profile(9, 'Pre-existing').toCompanion(0),
      ]);
      container.read(currentProfileIdProvider.notifier).value = 9;
      container
          .read(appSettingProvider.notifier)
          .update(
            (state) =>
                state.copyWith(restoreStrategy: RestoreStrategy.override),
          );

      await actionOf(container).applyRestore(
        MigrationData(
          configMap: const {
            'currentProfileId': 'not an int',
            'appSettingProps': {'hideIp': true},
          },
          profiles: [_profile(1, 'From backup')],
        ),
        RestoreOption.all,
      );

      final stored = await testDatabase.profilesDao.query().get();
      expect(stored.map((item) => item.label), ['From backup']);
      expect(container.read(currentProfileIdProvider), isNull);
      expect(container.read(appSettingProvider).hideIp, true);
    });
  });
}
