import 'dart:convert';

import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import '../special_roles.dart';
import 'pack_validator.dart';
import 'word_pack.dart';

/// A saved group of players (up to 3 groups).
class PlayerGroup {
  const PlayerGroup({
    required this.name,
    required this.players,
  });

  final String name;
  final List<String> players;

  PlayerGroup copyWith({
    String? name,
    List<String>? players,
  }) {
    return PlayerGroup(
      name: name ?? this.name,
      players: players ?? this.players,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'players': players,
      };

  factory PlayerGroup.fromJson(Map<String, dynamic> json) {
    return PlayerGroup(
      name: json['name'] as String? ?? '',
      players: (json['players'] as List?)?.whereType<String>().toList() ?? [],
    );
  }
}

/// Persisted user preferences and setup defaults stored alongside packs.
class StoredPreferences {
  const StoredPreferences({
    this.adultModeOptedIn = false,
    this.isDarkMode = false,
    this.soundEnabled = true,
    this.selectedMode = PackMode.simple,
    this.selectedPackIds = const {},
    this.playerNames = const [],
    this.savedPlayerGroups = const [],
    this.undercoverCount = 1,
    this.mrWhiteCount = 0,
    this.enabledSpecialRoles = const {},
    this.lastSyncCheckAt,
  });

  final bool adultModeOptedIn;
  final bool isDarkMode;
  final bool soundEnabled;
  final PackMode selectedMode;
  final Set<String> selectedPackIds;
  final List<String> playerNames;
  final List<PlayerGroup> savedPlayerGroups;
  final int undercoverCount;
  final int mrWhiteCount;
  final Set<SpecialRole> enabledSpecialRoles;
  final DateTime? lastSyncCheckAt;

  StoredPreferences copyWith({
    bool? adultModeOptedIn,
    bool? isDarkMode,
    bool? soundEnabled,
    PackMode? selectedMode,
    Set<String>? selectedPackIds,
    List<String>? playerNames,
    List<PlayerGroup>? savedPlayerGroups,
    int? undercoverCount,
    int? mrWhiteCount,
    Set<SpecialRole>? enabledSpecialRoles,
    DateTime? lastSyncCheckAt,
  }) {
    return StoredPreferences(
      adultModeOptedIn: adultModeOptedIn ?? this.adultModeOptedIn,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      selectedMode: selectedMode ?? this.selectedMode,
      selectedPackIds: selectedPackIds ?? this.selectedPackIds,
      playerNames: playerNames ?? this.playerNames,
      savedPlayerGroups: savedPlayerGroups ?? this.savedPlayerGroups,
      undercoverCount: undercoverCount ?? this.undercoverCount,
      mrWhiteCount: mrWhiteCount ?? this.mrWhiteCount,
      enabledSpecialRoles: enabledSpecialRoles ?? this.enabledSpecialRoles,
      lastSyncCheckAt: lastSyncCheckAt ?? this.lastSyncCheckAt,
    );
  }
}

/// Abstract local persistence contract for word packs, custom words, and preferences.
abstract class PackStorage {
  /// Opens underlying storage (idempotent).
  Future<void> init();

  /// Returns all locally stored built-in / synced word packs.
  Future<List<WordPack>> loadPacks();

  /// Inserts or replaces a single validated [WordPack] by its `id`.
  Future<void> savePack(WordPack pack);

  /// Replaces multiple packs atomically (for initial seeding or validated sync).
  Future<void> savePacks(Iterable<WordPack> packs);

  /// Seeds starter packs from assets into storage if missing or older version.
  ///
  /// Existing packs with equal or newer versions (e.g. updated via Firestore)
  /// are preserved untouched.
  Future<void> seedStarterPacks(Iterable<WordPack> starterPacks) async {
    final existing = {for (final p in await loadPacks()) p.id: p};
    final toWrite = <WordPack>[];

    for (final starter in starterPacks) {
      final current = existing[starter.id];
      if (current == null || starter.version > current.version) {
        toWrite.add(starter);
      }
    }

    if (toWrite.isNotEmpty) {
      await savePacks(toWrite);
    }
  }

  /// Loads player-created custom word pairs.
  Future<List<WordEntry>> loadCustomEntries();

  /// Persists the full list of player-created custom word pairs.
  Future<void> saveCustomEntries(List<WordEntry> entries);

  /// Loads saved app preferences and setup defaults.
  Future<StoredPreferences> loadPreferences();

  /// Saves app preferences and setup defaults.
  Future<void> savePreferences(StoredPreferences prefs);

  /// Convenience update for the last remote manifest check timestamp.
  Future<void> saveLastSyncCheckAt(DateTime timestamp) async {
    final current = await loadPreferences();
    await savePreferences(current.copyWith(lastSyncCheckAt: timestamp));
  }

  /// Closes underlying storage resources if needed.
  Future<void> close();
}

/// Hive-backed offline persistence using JSON-encoded records (no codegen required).
class HivePackStorage extends PackStorage {
  HivePackStorage({
    this.packsBoxName = 'word_packs',
    this.customBoxName = 'custom_words',
    this.prefsBoxName = 'app_prefs',
    this.customPath,
  });

  final String packsBoxName;
  final String customBoxName;
  final String prefsBoxName;

  /// Optional directory path (useful in tests without platform channels).
  final String? customPath;

  static const String _customEntriesKey = 'entries';
  static const String _prefsKey = 'preferences';

  Box<String>? _packsBox;
  Box<String>? _customBox;
  Box<String>? _prefsBox;
  bool _initialized = false;

  @override
  Future<void> init() async {
    if (_initialized) return;
    if (customPath != null) {
      Hive.init(customPath);
    } else {
      await Hive.initFlutter();
    }

    _packsBox = await Hive.openBox<String>(packsBoxName);
    _customBox = await Hive.openBox<String>(customBoxName);
    _prefsBox = await Hive.openBox<String>(prefsBoxName);
    _initialized = true;
  }

  Box<String> get _packs => _requireBox(_packsBox, packsBoxName);
  Box<String> get _custom => _requireBox(_customBox, customBoxName);
  Box<String> get _prefs => _requireBox(_prefsBox, prefsBoxName);

  Box<String> _requireBox(Box<String>? box, String name) {
    if (box == null || !box.isOpen) {
      throw StateError('Hive box "$name" is not initialized. Call init() first.');
    }
    return box;
  }

  @override
  Future<List<WordPack>> loadPacks() async {
    final packs = <WordPack>[];
    for (final raw in _packs.values) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          final pack = WordPack.fromJson(Map<String, dynamic>.from(decoded));
          if (PackValidator.validatePack(pack).isValid) {
            packs.add(pack);
          }
        }
      } catch (_) {
        // Ignore corrupted records so the app can still boot and re-seed from assets.
      }
    }
    return List.unmodifiable(packs);
  }

  @override
  Future<void> savePack(WordPack pack) async {
    PackValidator.validatePack(pack).throwIfInvalid();
    await _packs.put(pack.id, jsonEncode(pack.toJson()));
  }

  @override
  Future<void> savePacks(Iterable<WordPack> packs) async {
    final entries = <String, String>{};
    for (final pack in packs) {
      PackValidator.validatePack(pack).throwIfInvalid();
      entries[pack.id] = jsonEncode(pack.toJson());
    }
    await _packs.putAll(entries);
  }

  @override
  Future<List<WordEntry>> loadCustomEntries() async {
    final raw = _custom.get(_customEntriesKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final entries = <WordEntry>[];
      for (final item in decoded) {
        if (item is Map) {
          entries.add(WordEntry.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      return List.unmodifiable(entries);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveCustomEntries(List<WordEntry> entries) async {
    final encoded = jsonEncode(entries.map((e) => e.toJson()).toList());
    await _custom.put(_customEntriesKey, encoded);
  }

  @override
  Future<StoredPreferences> loadPreferences() async {
    final raw = _prefs.get(_prefsKey);
    if (raw == null || raw.isEmpty) return const StoredPreferences();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const StoredPreferences();
      final map = Map<String, dynamic>.from(decoded);

      final rawSelected = map['selectedPackIds'];
      final rawPlayers = map['playerNames'];
      final rawSpecials = map['enabledSpecialRoles'];
      final rawSync = map['lastSyncCheckAt'];

      return StoredPreferences(
        adultModeOptedIn: map['adultModeOptedIn'] == true,
        isDarkMode: map['isDarkMode'] == true,
        // Uses a fresh key so older builds that persisted a muted state do not
        // silently keep sound off after upgrading.
        soundEnabled: map['sfxEnabled'] != false,
        selectedMode: PackMode.tryParse(map['selectedMode']) ?? PackMode.simple,
        selectedPackIds: rawSelected is List
            ? rawSelected.whereType<String>().toSet()
            : const {},
        playerNames: rawPlayers is List
            ? rawPlayers.whereType<String>().toList()
            : const [],
        savedPlayerGroups: map['savedPlayerGroups'] is List
            ? (map['savedPlayerGroups'] as List)
                .whereType<Map>()
                .map((m) => PlayerGroup.fromJson(Map<String, dynamic>.from(m)))
                .toList()
            : const [],
        undercoverCount: map['undercoverCount'] is int
            ? map['undercoverCount'] as int
            : 1,
        mrWhiteCount: map['mrWhiteCount'] is int ? map['mrWhiteCount'] as int : 0,
        enabledSpecialRoles: rawSpecials is List
            ? rawSpecials
                .map(SpecialRoleX.tryParse)
                .whereType<SpecialRole>()
                .toSet()
            : const {},
        lastSyncCheckAt: rawSync is String ? DateTime.tryParse(rawSync) : null,
      );
    } catch (_) {
      return const StoredPreferences();
    }
  }

  @override
  Future<void> savePreferences(StoredPreferences prefs) async {
    final encoded = jsonEncode({
      'adultModeOptedIn': prefs.adultModeOptedIn,
      'isDarkMode': prefs.isDarkMode,
      'sfxEnabled': prefs.soundEnabled,
      'selectedMode': prefs.selectedMode.jsonValue,
      'selectedPackIds': prefs.selectedPackIds.toList(),
      'playerNames': prefs.playerNames,
      'savedPlayerGroups': prefs.savedPlayerGroups.map((g) => g.toJson()).toList(),
      'undercoverCount': prefs.undercoverCount,
      'mrWhiteCount': prefs.mrWhiteCount,
      'enabledSpecialRoles':
          prefs.enabledSpecialRoles.map((r) => r.name).toList(),
      'lastSyncCheckAt': prefs.lastSyncCheckAt?.toIso8601String(),
    });
    await _prefs.put(_prefsKey, encoded);
  }

  @override
  Future<void> close() async {
    if (!_initialized) return;
    await _packsBox?.close();
    await _customBox?.close();
    await _prefsBox?.close();
    _initialized = false;
  }
}

/// Pure in-memory implementation of [PackStorage] for fast deterministic tests.
class InMemoryPackStorage extends PackStorage {
  InMemoryPackStorage({
    Iterable<WordPack> initialPacks = const [],
    List<WordEntry> initialCustomEntries = const [],
    StoredPreferences initialPreferences = const StoredPreferences(),
  })  : _packs = {for (final p in initialPacks) p.id: p},
        _customEntries = List<WordEntry>.from(initialCustomEntries),
        _preferences = initialPreferences;

  final Map<String, WordPack> _packs;
  List<WordEntry> _customEntries;
  StoredPreferences _preferences;

  @override
  Future<void> init() async {}

  @override
  Future<List<WordPack>> loadPacks() async => List.unmodifiable(_packs.values);

  @override
  Future<void> savePack(WordPack pack) async {
    PackValidator.validatePack(pack).throwIfInvalid();
    _packs[pack.id] = pack;
  }

  @override
  Future<void> savePacks(Iterable<WordPack> packs) async {
    for (final pack in packs) {
      PackValidator.validatePack(pack).throwIfInvalid();
    }
    for (final pack in packs) {
      _packs[pack.id] = pack;
    }
  }

  @override
  Future<List<WordEntry>> loadCustomEntries() async =>
      List.unmodifiable(_customEntries);

  @override
  Future<void> saveCustomEntries(List<WordEntry> entries) async {
    _customEntries = List<WordEntry>.from(entries);
  }

  @override
  Future<StoredPreferences> loadPreferences() async => _preferences;

  @override
  Future<void> savePreferences(StoredPreferences prefs) async {
    _preferences = prefs;
  }

  @override
  Future<void> close() async {}
}
