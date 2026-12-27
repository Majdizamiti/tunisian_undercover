import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/data/app_state.dart';
import 'package:game/data/firestore_sync_service.dart';
import 'package:game/data/pack_loader.dart';
import 'package:game/data/pack_storage.dart';
import 'package:game/data/word_pack.dart';
import 'package:game/special_roles.dart';

class _FakeRemoteClient extends RemotePackClient {
  _FakeRemoteClient({
    required this.manifest,
    required this.packs,
    this.shouldThrow = false,
  });

  RemotePackManifest manifest;
  Map<String, WordPack> packs;
  bool shouldThrow;
  int manifestCalls = 0;
  final List<String> fetchedPackIds = [];

  @override
  Future<RemotePackManifest> fetchManifest() async {
    manifestCalls++;
    if (shouldThrow) throw Exception('Offline');
    return manifest;
  }

  @override
  Future<WordPack> fetchPack(String packId) async {
    fetchedPackIds.add(packId);
    if (shouldThrow) throw Exception('Offline');
    final pack = packs[packId];
    if (pack == null) throw StateError('Missing fake pack $packId');
    return pack;
  }
}

class _FakeAssetBundle extends CachingAssetBundle {
  _FakeAssetBundle(this.assets);

  final Map<String, String> assets;

  @override
  Future<ByteData> load(String key) async {
    final value = assets[key];
    if (value == null) throw FlutterError('Missing asset $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(value)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final value = assets[key];
    if (value == null) throw FlutterError('Missing asset $key');
    return value;
  }
}

void main() {
  const foodV1 = WordPack(
    id: 'food',
    name: 'الماكلة',
    mode: PackMode.simple,
    version: 1,
    entries: [
      WordEntry(civil: 'كسكسي', undercover: 'مقرونة'),
    ],
  );

  const foodV2 = WordPack(
    id: 'food',
    name: 'الماكلة',
    mode: PackMode.simple,
    version: 2,
    entries: [
      WordEntry(civil: 'كسكسي', undercover: 'مقرونة'),
      WordEntry(civil: 'بريك', undercover: 'ملسوقة'),
    ],
  );

  const placesV1 = WordPack(
    id: 'places',
    name: 'البلايص',
    mode: PackMode.simple,
    version: 1,
    entries: [
      WordEntry(civil: 'شط', undercover: 'بيسين'),
    ],
  );

  group('HivePackStorage real persistence', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('derja_game_hive_test_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test('persists packs, custom words, and preferences across reopen', () async {
      final syncTime = DateTime.utc(2026, 12, 24, 10, 30);
      final first = HivePackStorage(
        customPath: tempDir.path,
        packsBoxName: 'p_test',
        customBoxName: 'c_test',
        prefsBoxName: 'pr_test',
      );
      await first.init();
      await first.seedStarterPacks([foodV1]);
      await first.saveCustomEntries(const [
        WordEntry(civil: 'هريسة', undercover: 'كمون', civilArabizi: 'harissa'),
      ]);
      await first.savePreferences(
        StoredPreferences(
          adultModeOptedIn: true,
          isDarkMode: true,
          selectedMode: PackMode.adult,
          selectedPackIds: {'food'},
          playerNames: ['أمير', 'نور', 'رامي'],
          undercoverCount: 1,
          mrWhiteCount: 0,
          enabledSpecialRoles: {
            SpecialRole.goddessOfJustice,
            SpecialRole.lovers,
          },
          lastSyncCheckAt: syncTime,
        ),
      );
      await first.close();

      final second = HivePackStorage(
        customPath: tempDir.path,
        packsBoxName: 'p_test',
        customBoxName: 'c_test',
        prefsBoxName: 'pr_test',
      );
      await second.init();

      final loadedPacks = await second.loadPacks();
      final loadedCustom = await second.loadCustomEntries();
      final loadedPrefs = await second.loadPreferences();

      expect(loadedPacks.map((p) => '${p.id}@${p.version}'), ['food@1']);
      expect(loadedCustom.single.civil, 'هريسة');
      expect(loadedCustom.single.civilArabizi, 'harissa');
      expect(loadedPrefs.adultModeOptedIn, isTrue);
      expect(loadedPrefs.isDarkMode, isTrue);
      expect(
        loadedPrefs.enabledSpecialRoles,
        {SpecialRole.goddessOfJustice, SpecialRole.lovers},
      );
      expect(loadedPrefs.selectedMode, PackMode.adult);
      expect(loadedPrefs.playerNames, ['أمير', 'نور', 'رامي']);
      expect(loadedPrefs.lastSyncCheckAt, syncTime);

      await second.close();
    });

    test('seedStarterPacks preserves newer synced versions and upgrades older ones', () async {
      final storage = InMemoryPackStorage(initialPacks: [foodV2]);
      await storage.seedStarterPacks([foodV1, placesV1]);

      final byId = {for (final p in await storage.loadPacks()) p.id: p};
      expect(byId['food']?.version, 2);
      expect(byId['places']?.version, 1);

      const placesV2 = WordPack(
        id: 'places',
        name: 'البلايص',
        mode: PackMode.simple,
        version: 2,
        entries: [
          WordEntry(civil: 'شط', undercover: 'بيسين'),
          WordEntry(civil: 'سوق', undercover: 'مدينة'),
        ],
      );
      await storage.seedStarterPacks([placesV2]);
      final updatedById = {for (final p in await storage.loadPacks()) p.id: p};
      expect(updatedById['places']?.version, 2);
    });
  });

  group('PackSyncService daily manifest sync', () {
    test('returns notConfigured with NoopRemotePackClient', () async {
      final storage = InMemoryPackStorage(initialPacks: [foodV1]);
      final service = PackSyncService(
        storage: storage,
        remoteClient: const NoopRemotePackClient(),
      );

      final result = await service.syncIfDue();
      expect(result.status, PackSyncStatus.notConfigured);
      expect((await storage.loadPacks()).single.version, 1);
    });

    test('enforces 24h rate limit and supports force refresh', () async {
      var now = DateTime.utc(2026, 12, 24, 12, 0);
      final storage = InMemoryPackStorage(initialPacks: [foodV1]);
      final remote = _FakeRemoteClient(
        manifest: const RemotePackManifest(
          schemaVersion: 1,
          packs: [
            RemotePackManifestEntry(
              id: 'food',
              name: 'الماكلة',
              mode: PackMode.simple,
              version: 1,
            ),
          ],
        ),
        packs: {'food': foodV1},
      );
      final service = PackSyncService(
        storage: storage,
        remoteClient: remote,
        clock: () => now,
      );

      final first = await service.syncIfDue();
      expect(first.status, PackSyncStatus.upToDate);
      expect(remote.manifestCalls, 1);

      // 12 hours later -> skipped
      now = now.add(const Duration(hours: 12));
      final skipped = await service.syncIfDue();
      expect(skipped.status, PackSyncStatus.skippedRateLimited);
      expect(remote.manifestCalls, 1);

      // force: true bypasses interval
      final forced = await service.syncIfDue(force: true);
      expect(forced.status, PackSyncStatus.upToDate);
      expect(remote.manifestCalls, 2);

      // 24 hours later -> due again
      now = now.add(const Duration(hours: 24));
      final nextDay = await service.syncIfDue();
      expect(nextDay.status, PackSyncStatus.upToDate);
      expect(remote.manifestCalls, 3);
    });

    test('downloads only newer/new packs and replaces atomically after validation', () async {
      final storage = InMemoryPackStorage(initialPacks: [foodV1, placesV1]);
      final remote = _FakeRemoteClient(
        manifest: const RemotePackManifest(
          schemaVersion: 1,
          packs: [
            RemotePackManifestEntry(
              id: 'food',
              name: 'الماكلة',
              mode: PackMode.simple,
              version: 2,
            ),
            RemotePackManifestEntry(
              id: 'places',
              name: 'البلايص',
              mode: PackMode.simple,
              version: 1,
            ),
          ],
        ),
        packs: {'food': foodV2, 'places': placesV1},
      );
      final service = PackSyncService(storage: storage, remoteClient: remote);

      final result = await service.syncIfDue();
      expect(result.status, PackSyncStatus.updated);
      expect(result.updatedPackIds, ['food']);
      expect(remote.fetchedPackIds, ['food']); // places v1 was NOT re-downloaded

      final byId = {for (final p in await storage.loadPacks()) p.id: p};
      expect(byId['food']?.version, 2);
      expect(byId['food']?.entries.length, 2);
    });

    test('rejects invalid remote pack (reversed pair conflict) and keeps old packs', () async {
      const badFoodV2 = WordPack(
        id: 'food',
        name: 'الماكلة',
        mode: PackMode.simple,
        version: 2,
        entries: [
          // Reverses existing pair from placesV1 ("شط", "بيسين")
          WordEntry(civil: 'بيسين', undercover: 'شط'),
        ],
      );

      final storage = InMemoryPackStorage(initialPacks: [foodV1, placesV1]);
      final remote = _FakeRemoteClient(
        manifest: const RemotePackManifest(
          schemaVersion: 1,
          packs: [
            RemotePackManifestEntry(
              id: 'food',
              name: 'الماكلة',
              mode: PackMode.simple,
              version: 2,
            ),
          ],
        ),
        packs: {'food': badFoodV2},
      );
      final service = PackSyncService(storage: storage, remoteClient: remote);

      final result = await service.syncIfDue();
      expect(result.status, PackSyncStatus.rejectedInvalid);

      final byId = {for (final p in await storage.loadPacks()) p.id: p};
      expect(byId['food']?.version, 1);
      expect(byId['food']?.entries.single.civil, 'كسكسي');
    });

    test('preserves local packs on remote network failure', () async {
      final storage = InMemoryPackStorage(initialPacks: [foodV1]);
      final remote = _FakeRemoteClient(
        manifest: const RemotePackManifest(schemaVersion: 1, packs: []),
        packs: {},
        shouldThrow: true,
      );
      final service = PackSyncService(storage: storage, remoteClient: remote);

      final result = await service.syncIfDue();
      expect(result.status, PackSyncStatus.failed);
      expect((await storage.loadPacks()).single.version, 1);
    });
  });

  group('AppState persistence and sync integration', () {
    test('seeds from assets, syncs remote v2, and hydrates state in a new instance', () async {
      final bundle = _FakeAssetBundle({
        PackLoader.defaultManifestPath: jsonEncode({
          'schemaVersion': 1,
          'packs': [
            {
              'id': 'food',
              'name': 'الماكلة',
              'mode': 'simple',
              'version': 1,
              'file': 'assets/packs/food.json',
            },
          ],
        }),
        'assets/packs/food.json': jsonEncode(foodV1.toJson()),
      });

      final storage = InMemoryPackStorage();
      final remote = _FakeRemoteClient(
        manifest: const RemotePackManifest(
          schemaVersion: 1,
          packs: [
            RemotePackManifestEntry(
              id: 'food',
              name: 'الماكلة',
              mode: PackMode.simple,
              version: 2,
            ),
          ],
        ),
        packs: {'food': foodV2},
      );

      final first = AppState(
        packLoader: PackLoader(bundle: bundle),
        storage: storage,
        remoteClient: remote,
      );
      await first.loadPacks(checkRemote: false);
      expect(first.builtInPacksForMode(PackMode.simple).single.version, 1);

      expect(first.addCustomPair(const WordEntry(civil: 'لبن', undercover: 'رايب')), isNull);
      final syncResult = await first.syncPacks(force: true);
      expect(syncResult.status, PackSyncStatus.updated);
      expect(first.builtInPacksForMode(PackMode.simple).single.version, 2);

      // Simulate restarting the app with the same persistent storage
      final restarted = AppState(
        packLoader: PackLoader(bundle: bundle),
        storage: storage,
        remoteClient: const NoopRemotePackClient(),
      );
      await restarted.loadPacks(checkRemote: false);

      expect(restarted.builtInPacksForMode(PackMode.simple).single.version, 2);
      expect(restarted.customPack.entries.single.civil, 'لبن');

      first.dispose();
      restarted.dispose();
    });
  });
}
