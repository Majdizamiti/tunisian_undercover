import 'pack_storage.dart';
import 'pack_validator.dart';
import 'word_pack.dart';

/// Remote manifest entry stored in Firestore (`word_pack_meta/manifest`).
class RemotePackManifestEntry {
  const RemotePackManifestEntry({
    required this.id,
    required this.name,
    required this.mode,
    required this.version,
  });

  final String id;
  final String name;
  final PackMode mode;
  final int version;

  factory RemotePackManifestEntry.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final mode = PackMode.tryParse(json['mode']);
    final version = json['version'];

    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Remote manifest entry id must be a non-empty string.');
    }
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Remote manifest entry name must be a non-empty string.');
    }
    if (mode == null) {
      throw FormatException(
        'Remote manifest entry mode must be "simple" or "adult" (got ${json['mode']}).',
      );
    }
    if (version is! int || version < 1) {
      throw const FormatException('Remote manifest entry version must be a positive integer.');
    }

    return RemotePackManifestEntry(
      id: id.trim(),
      name: name.trim(),
      mode: mode,
      version: version,
    );
  }
}

/// Versioned manifest published in Firestore (`word_pack_meta/manifest`).
class RemotePackManifest {
  const RemotePackManifest({
    required this.schemaVersion,
    required this.packs,
  });

  final int schemaVersion;
  final List<RemotePackManifestEntry> packs;

  factory RemotePackManifest.fromJson(Map<String, dynamic> json) {
    final schemaVersion = json['schemaVersion'];
    final rawPacks = json['packs'];
    if (schemaVersion is! int || schemaVersion < 1) {
      throw const FormatException('Remote manifest schemaVersion must be >= 1.');
    }
    if (rawPacks is! List) {
      throw const FormatException('Remote manifest packs must be a list.');
    }
    final packs = <RemotePackManifestEntry>[];
    for (var i = 0; i < rawPacks.length; i++) {
      final item = rawPacks[i];
      if (item is! Map) {
        throw FormatException('Remote manifest packs[$i] must be a map.');
      }
      packs.add(RemotePackManifestEntry.fromJson(Map<String, dynamic>.from(item)));
    }
    return RemotePackManifest(
      schemaVersion: schemaVersion,
      packs: List.unmodifiable(packs),
    );
  }
}

/// Read-only remote source for versioned word pack updates (backed by Cloud Firestore
/// once `firebase_core` + `cloud_firestore` and `google-services.json` are configured).
abstract class RemotePackClient {
  const RemotePackClient();

  /// Returns `true` when remote sync is configured and available.
  bool get isConfigured => true;

  /// Fetches `word_pack_meta/manifest` from the remote store.
  Future<RemotePackManifest> fetchManifest();

  /// Fetches a single pack document from `word_packs/{packId}`.
  Future<WordPack> fetchPack(String packId);
}

/// Safe offline stub used until a Firebase project is connected to the app.
class NoopRemotePackClient extends RemotePackClient {
  const NoopRemotePackClient();

  @override
  bool get isConfigured => false;

  @override
  Future<RemotePackManifest> fetchManifest() {
    throw UnsupportedError('Firebase Firestore is not configured yet.');
  }

  @override
  Future<WordPack> fetchPack(String packId) {
    throw UnsupportedError('Firebase Firestore is not configured yet.');
  }
}

/// Outcome of a manifest sync attempt.
enum PackSyncStatus {
  /// Remote client is not configured (Firebase pending setup).
  notConfigured,

  /// Skipped because a check already ran within [PackSyncService.checkInterval].
  skippedRateLimited,

  /// Remote manifest matches or is older than local stored versions.
  upToDate,

  /// One or more packs passed full validation and replaced local versions.
  updated,

  /// Downloaded packs failed schema or catalog validation; old packs preserved.
  rejectedInvalid,

  /// Network or remote error occurred; old local packs preserved.
  failed,
}

/// Structured result describing what [PackSyncService.syncIfDue] did.
class PackSyncResult {
  const PackSyncResult({
    required this.status,
    this.updatedPackIds = const [],
    this.message,
  });

  final PackSyncStatus status;
  final List<String> updatedPackIds;
  final String? message;

  bool get didUpdate => status == PackSyncStatus.updated && updatedPackIds.isNotEmpty;
}

/// Checks a remote Firestore manifest at most once a day, downloads only newer
/// pack versions, and validates the merged catalog before replacing local packs.
///
/// Expected Firestore paths (see `firestore.rules`):
/// - `word_pack_meta/manifest` -> `{ schemaVersion: int, packs: [{ id, name, mode, version }] }`
/// - `word_packs/{packId}` -> `{ id, name, mode, version, entries: [...] }`
class PackSyncService {
  PackSyncService({
    required this.storage,
    required this.remoteClient,
    this.checkInterval = defaultCheckInterval,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// Per project spec: manifest is checked at most once every 24 hours.
  static const Duration defaultCheckInterval = Duration(hours: 24);

  final PackStorage storage;
  final RemotePackClient remoteClient;
  final Duration checkInterval;
  final DateTime Function() _clock;

  /// Checks whether [checkInterval] has elapsed since the last manifest check.
  Future<bool> isCheckDue() async {
    final prefs = await storage.loadPreferences();
    final lastCheck = prefs.lastSyncCheckAt;
    if (lastCheck == null) return true;
    return _clock().difference(lastCheck) >= checkInterval;
  }

  /// Performs a rate-limited sync. Set [force] to `true` for a user-initiated check.
  Future<PackSyncResult> syncIfDue({bool force = false}) async {
    if (!remoteClient.isConfigured) {
      return const PackSyncResult(
        status: PackSyncStatus.notConfigured,
        message: 'تحديثات السحابة غير مفعّلة بعد — الحزم المحلية جاهزة أوفلاين.',
      );
    }

    if (!force && !await isCheckDue()) {
      return const PackSyncResult(
        status: PackSyncStatus.skippedRateLimited,
        message: 'الحزم تفحّصت اليوم قبل.',
      );
    }

    try {
      final localPacks = await storage.loadPacks();
      final localById = {for (final p in localPacks) p.id: p};

      final manifest = await remoteClient.fetchManifest();
      final now = _clock();

      final outdatedEntries = manifest.packs.where((remote) {
        final local = localById[remote.id];
        return local == null || remote.version > local.version;
      }).toList();

      if (outdatedEntries.isEmpty) {
        await storage.saveLastSyncCheckAt(now);
        return const PackSyncResult(
          status: PackSyncStatus.upToDate,
          message: 'الحزم محدثة لآخر نسخة.',
        );
      }

      // Download all changed packs into a staging map before touching local storage.
      final downloaded = <String, WordPack>{};
      for (final entry in outdatedEntries) {
        final pack = await remoteClient.fetchPack(entry.id);
        if (pack.id != entry.id ||
            pack.name != entry.name ||
            pack.mode != entry.mode ||
            pack.version != entry.version) {
          await storage.saveLastSyncCheckAt(now);
          return PackSyncResult(
            status: PackSyncStatus.rejectedInvalid,
            message: 'بيانات الحزمة "${entry.id}" ما تطابقش الفهرس.',
          );
        }
        downloaded[pack.id] = pack;
      }

      // Build merged candidate catalog and validate BEFORE replacing any local pack.
      final mergedCatalog = <String, WordPack>{
        ...localById,
        ...downloaded,
      };
      final validation = PackValidator.validateCatalog(mergedCatalog.values);
      if (!validation.isValid) {
        await storage.saveLastSyncCheckAt(now);
        return PackSyncResult(
          status: PackSyncStatus.rejectedInvalid,
          message:
              'رفض التحديث لوجود أخطاء في التحقق (${validation.errors.length}). '
              'تم الاحتفاظ بالحزم القديمة.',
        );
      }

      // Safe replacement: only reached when every downloaded pack + full catalog passed.
      await storage.savePacks(downloaded.values);
      await storage.saveLastSyncCheckAt(now);

      return PackSyncResult(
        status: PackSyncStatus.updated,
        updatedPackIds: List.unmodifiable(downloaded.keys),
        message: 'تم تحديث ${downloaded.length} حزمة بنجاح.',
      );
    } catch (error) {
      return PackSyncResult(
        status: PackSyncStatus.failed,
        message: 'تعذّر التحديث توا — تم الاحتفاظ بالحزم المحلية. ($error)',
      );
    }
  }
}
