import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../game.dart';
import '../services/game_audio.dart';
import 'firestore_sync_service.dart';
import 'pack_loader.dart';
import 'pack_storage.dart';
import 'pack_validator.dart';
import 'word_pack.dart';

/// Holds app configuration, persisted word packs, custom words, sync state, and active game state.
class AppState extends ChangeNotifier {
  AppState({
    PackLoader? packLoader,
    PackStorage? storage,
    RemotePackClient? remoteClient,
    List<WordPack>? initialPacks,
  })  : _packLoader = packLoader ?? PackLoader(),
        _storage = storage ?? InMemoryPackStorage(),
        _remoteClient = remoteClient ?? const NoopRemotePackClient() {
    _syncService = PackSyncService(
      storage: _storage,
      remoteClient: _remoteClient,
    );
    if (initialPacks != null) {
      _allBuiltInPacks = List.unmodifiable(initialPacks);
      _isLoaded = true;
      _ensureValidSelection();
    }
  }

  /// Reserved ID for the player-created custom words pack.
  static const String customPackId = 'custom_words';

  final PackLoader _packLoader;
  final PackStorage _storage;
  final RemotePackClient _remoteClient;
  late final PackSyncService _syncService;
  final Set<String> _recentlyUsedKeys = {};
  final Map<String, int> _playerColorIndexById = {};

  bool _isLoading = false;
  bool _isLoaded = false;
  bool _isSyncing = false;
  String? _loadError;
  PackSyncResult? _lastSyncResult;
  DateTime? _lastSyncCheckAt;

  List<WordPack> _allBuiltInPacks = const [];
  final List<WordEntry> _customEntries = [];

  /// Compliance rule: "+18" mode is off by default and requires explicit opt-in.
  bool _adultModeOptedIn = false;
  bool _isDarkMode = false;
  bool _soundEnabled = true;
  PackMode _selectedMode = PackMode.simple;
  final Set<String> _selectedPackIds = {};

  final List<String> _playerNames = [];
  List<PlayerGroup> _savedPlayerGroups = [];
  List<PlayerGroup> get savedPlayerGroups => List.unmodifiable(_savedPlayerGroups);
  int _undercoverCount = 1;
  int _mrWhiteCount = 0;
  final Set<SpecialRole> _enabledSpecialRoles = {};

  final Map<String, PlayerScore> _scoreboard = {};
  String? _recordedFinishedGameId;

  Game? _activeGame;

  Map<String, PlayerScore> get scoreboard => Map.unmodifiable(_scoreboard);

  List<PlayerScore> get sortedScoreboard {
    final list = _scoreboard.values.toList();
    list.sort((a, b) {
      final cmpPoints = b.totalPoints.compareTo(a.totalPoints);
      if (cmpPoints != 0) return cmpPoints;
      return b.wins.compareTo(a.wins);
    });
    return list;
  }

  void recordFinishedGameIfNeeded(Game game) {
    if (game.phase != GamePhase.finished || game.winner == null) return;
    if (_recordedFinishedGameId == game.id) return;
    _recordedFinishedGameId = game.id;

    final winner = game.winner!;
    for (final player in game.players) {
      final isCivilWinner = winner == Winner.civilians && player.role == Role.civil;
      final isUndercoverWinner = winner == Winner.outsiders && player.role == Role.undercover;
      final isMrWhiteWinner = winner == Winner.mrWhite && player.role == Role.mrWhite;
      final isWinner = isCivilWinner || isUndercoverWinner || isMrWhiteWinner;

      int basePoints = 0;
      if (isCivilWinner) basePoints = 2;
      if (isUndercoverWinner) basePoints = 3;
      if (isMrWhiteWinner) basePoints = 3;

      final bonus = game.bonusPointsFor(player.id);
      final roundPoints = basePoints + bonus;

      final existing = _scoreboard[player.name] ?? PlayerScore(name: player.name);
      _scoreboard[player.name] = existing.copyWith(
        totalPoints: existing.totalPoints + roundPoints,
        wins: existing.wins + (isWinner ? 1 : 0),
        gamesPlayed: existing.gamesPlayed + 1,
        civilianWins: existing.civilianWins + (isCivilWinner ? 1 : 0),
        undercoverWins: existing.undercoverWins + (isUndercoverWinner ? 1 : 0),
        mrWhiteWins: existing.mrWhiteWins + (isMrWhiteWinner ? 1 : 0),
        lastRoundPoints: roundPoints,
      );
    }
    notifyListeners();
  }

  void resetScoreboard() {
    _scoreboard.clear();
    _recordedFinishedGameId = null;
    notifyListeners();
  }

  bool get isLoading => _isLoading;
  bool get isLoaded => _isLoaded;
  bool get isSyncing => _isSyncing;
  String? get loadError => _loadError;
  PackSyncResult? get lastSyncResult => _lastSyncResult;
  DateTime? get lastSyncCheckAt => _lastSyncCheckAt;
  bool get isRemoteSyncConfigured => _remoteClient.isConfigured;

  bool get adultModeOptedIn => _adultModeOptedIn;
  bool get isDarkMode => _isDarkMode;
  bool get soundEnabled => _soundEnabled;
  PackMode get selectedMode => _selectedMode;

  List<String> get playerNames => List.unmodifiable(_playerNames);
  int get undercoverCount => _undercoverCount;
  int get mrWhiteCount => _mrWhiteCount;
  Set<SpecialRole> get enabledSpecialRoles =>
      Set.unmodifiable(_enabledSpecialRoles);
  int get civilCount =>
      (_playerNames.length - _undercoverCount - _mrWhiteCount).clamp(0, Game.maxPlayers);

  Game? get activeGame => _activeGame;

  /// Returns the player's stable avatar color index for the active game.
  int avatarColorIndexFor(Player player) {
    return _playerColorIndexById[player.id] ?? 0;
  }

  /// Personal player-created pack.
  WordPack get customPack => WordPack(
        id: customPackId,
        name: 'كلماتي الخاصة',
        mode: PackMode.simple,
        version: 1,
        entries: List.unmodifiable(_customEntries),
      );

  /// Built-in packs visible for the currently unlocked mode(s).
  List<WordPack> get availableBuiltInPacks {
    return PackValidator.filterByMode(
      _allBuiltInPacks,
      includeAdult: _adultModeOptedIn,
    );
  }

  /// Built-in packs matching [mode], respecting the adult opt-in gate.
  List<WordPack> builtInPacksForMode(PackMode mode) {
    if (mode == PackMode.adult && !_adultModeOptedIn) return const [];
    return List.unmodifiable(
      _allBuiltInPacks.where((pack) => pack.mode == mode),
    );
  }

  /// Currently selected pack IDs (including [customPackId] if selected and non-empty).
  Set<String> get selectedPackIds => Set.unmodifiable(_selectedPackIds);

  /// All selectable word packs available right now.
  List<WordPack> get selectablePacks => [
        ...availableBuiltInPacks,
        if (_customEntries.isNotEmpty) customPack,
      ];

  /// Packs actively included in the word pool for the next game.
  List<WordPack> get activeWordPacks {
    final allowed = selectablePacks;
    return allowed
        .where((pack) => _selectedPackIds.contains(pack.id))
        .where((pack) => pack.id == customPackId || pack.mode == _selectedMode)
        .toList();
  }

  /// Total word pairs currently available in [activeWordPacks].
  int get activePairCount =>
      activeWordPacks.fold(0, (sum, pack) => sum + pack.entries.length);

  /// Initializes local storage, seeds starter JSON assets if needed, hydrates
  /// saved preferences & custom words, and kicks off a daily remote sync check.
  Future<void> loadPacks({bool force = false, bool checkRemote = true}) async {
    if (_isLoading || (_isLoaded && !force)) return;
    _isLoading = true;
    _loadError = null;
    notifyListeners();

    try {
      await _storage.init();

      // Seed bundled starter packs into local Hive storage without overwriting newer versions.
      final starterPacks = await _packLoader.loadStarterPacks(includeAdult: true);
      await _storage.seedStarterPacks(starterPacks);

      final storedPacks = await _storage.loadPacks();
      final storedCustom = await _storage.loadCustomEntries();
      final storedPrefs = await _storage.loadPreferences();

      _allBuiltInPacks = storedPacks.isNotEmpty ? storedPacks : starterPacks;
      _customEntries
        ..clear()
        ..addAll(storedCustom);

      _adultModeOptedIn = storedPrefs.adultModeOptedIn;
      _isDarkMode = storedPrefs.isDarkMode;
      _soundEnabled = storedPrefs.soundEnabled;
      GameAudio.instance.setEnabled(_soundEnabled);
      _selectedMode =
          storedPrefs.selectedMode == PackMode.adult && !_adultModeOptedIn
              ? PackMode.simple
              : storedPrefs.selectedMode;
      _selectedPackIds
        ..clear()
        ..addAll(storedPrefs.selectedPackIds);

      if (storedPrefs.playerNames.length >= Game.minPlayers &&
          storedPrefs.playerNames.length <= Game.maxPlayers) {
        _playerNames
          ..clear()
          ..addAll(storedPrefs.playerNames);
      }
      _savedPlayerGroups
        ..clear()
        ..addAll(storedPrefs.savedPlayerGroups);
      _undercoverCount = storedPrefs.undercoverCount;
      _mrWhiteCount = storedPrefs.mrWhiteCount;
      _enabledSpecialRoles
        ..clear()
        ..addAll(storedPrefs.enabledSpecialRoles);
      _lastSyncCheckAt = storedPrefs.lastSyncCheckAt;
      _clampRoleCounts();

      _isLoaded = true;
      _ensureValidSelection();
    } catch (error) {
      _loadError = error.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    if (checkRemote && _isLoaded && _remoteClient.isConfigured) {
      unawaited(syncPacks(force: false));
    }
  }

  /// Checks the remote Firestore manifest (rate-limited to once per day unless [force] is `true`).
  Future<PackSyncResult> syncPacks({bool force = false}) async {
    if (_isSyncing) {
      return const PackSyncResult(
        status: PackSyncStatus.skippedRateLimited,
        message: 'التحديث جاري حالياً...',
      );
    }

    _isSyncing = true;
    notifyListeners();

    try {
      final result = await _syncService.syncIfDue(force: force);
      _lastSyncResult = result;

      final prefs = await _storage.loadPreferences();
      _lastSyncCheckAt = prefs.lastSyncCheckAt;

      if (result.didUpdate) {
        _allBuiltInPacks = await _storage.loadPacks();
        _ensureValidSelection();
      }
      return result;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  /// Switches the active content mode.
  ///
  /// Returns `false` if switching to [PackMode.adult] requires passing the age
  /// gate first (caller should navigate to the age confirmation screen).
  bool trySelectMode(PackMode mode) {
    if (mode == PackMode.adult && !_adultModeOptedIn) {
      return false;
    }
    if (_selectedMode == mode) return true;
    _selectedMode = mode;
    _ensureValidSelection();
    _persistPreferences();
    notifyListeners();
    return true;
  }

  /// Unlocks and activates "+18" mode after explicit age confirmation and opt-in.
  void enableAdultMode() {
    _adultModeOptedIn = true;
    _selectedMode = PackMode.adult;
    _ensureValidSelection();
    _persistPreferences();
    notifyListeners();
  }

  /// Turns off "+18" mode and falls back to [PackMode.simple].
  void disableAdultMode() {
    _adultModeOptedIn = false;
    _selectedMode = PackMode.simple;
    for (final pack in _allBuiltInPacks.where((p) => p.mode == PackMode.adult)) {
      _selectedPackIds.remove(pack.id);
    }
    _ensureValidSelection();
    _persistPreferences();
    notifyListeners();
  }

  /// Toggles dark mode and persists the choice locally.
  void toggleDarkMode() {
    setDarkMode(!_isDarkMode);
  }

  /// Sets dark mode explicitly and persists the choice locally.
  void setDarkMode(bool enabled) {
    if (_isDarkMode == enabled) return;
    _isDarkMode = enabled;
    _persistPreferences();
    notifyListeners();
  }

  /// Toggles sound effects and persists the choice locally.
  void toggleSoundEnabled() {
    setSoundEnabled(!_soundEnabled);
  }

  /// Sets sound effects on/off, updates the audio engine and persists locally.
  void setSoundEnabled(bool enabled) {
    if (_soundEnabled == enabled) return;
    _soundEnabled = enabled;
    GameAudio.instance.setEnabled(enabled);
    if (enabled) {
      unawaited(GameAudio.instance.play(GameSfx.sparkle));
    }
    _persistPreferences();
    notifyListeners();
  }

  /// Toggles whether a pack is selected for play.
  ///
  /// Ensures at least one pack stays selected in the current mode if possible.
  void togglePackSelection(String packId) {
    if (_selectedPackIds.contains(packId)) {
      final remainingInMode = activeWordPacks.where((p) => p.id != packId);
      if (remainingInMode.isEmpty) return;
      _selectedPackIds.remove(packId);
    } else {
      if (packId == customPackId && _customEntries.isEmpty) return;
      _selectedPackIds.add(packId);
    }
    _persistPreferences();
    notifyListeners();
  }

  /// Selects all available packs for the current mode.
  void selectAllPacksForCurrentMode() {
    final packs = builtInPacksForMode(_selectedMode);
    for (final p in packs) {
      _selectedPackIds.add(p.id);
    }
    if (_customEntries.isNotEmpty) {
      _selectedPackIds.add(customPackId);
    }
    _persistPreferences();
    notifyListeners();
  }

  /// Deselects all packs for the current mode, ensuring at least one remains valid.
  void deselectAllPacksForCurrentMode() {
    final packs = builtInPacksForMode(_selectedMode);
    for (final p in packs) {
      _selectedPackIds.remove(p.id);
    }
    _ensureValidSelection();
    _persistPreferences();
    notifyListeners();
  }

  /// Adds a player (up to [Game.maxPlayers]). Returns an error message or `null`.
  String? addPlayer(String rawName) {
    if (_playerNames.length >= Game.maxPlayers) {
      return 'أقصى عدد لاعبين هو ${Game.maxPlayers}.';
    }
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) {
      return 'اكتب اسم اللاعب أولاً.';
    }
    _playerNames.add(trimmed);
    _clampRoleCounts();
    _persistPreferences();
    notifyListeners();
    return null;
  }

  /// Removes player at [index].
  void removePlayer(int index) {
    if (index < 0 || index >= _playerNames.length) return;
    _playerNames.removeAt(index);
    _clampRoleCounts();
    _persistPreferences();
    notifyListeners();
  }

  /// Updates player display name at [index].
  String? updatePlayerName(int index, String rawName) {
    if (index < 0 || index >= _playerNames.length) return null;
    final trimmed = rawName.trim();
    if (trimmed.isEmpty) return 'الاسم ما ينجمش يكون فارغ.';
    _playerNames[index] = trimmed;
    _persistPreferences();
    notifyListeners();
    return null;
  }

  /// Shuffles the player order randomly.
  void shufflePlayerNames() {
    if (_playerNames.length <= 1) return;
    _playerNames.shuffle();
    _persistPreferences();
    notifyListeners();
  }

  /// Clears the player list.
  void resetDefaultPlayers() {
    _playerNames.clear();
    _clampRoleCounts();
    _persistPreferences();
    notifyListeners();
  }

  /// Clears all players from setup.
  void clearAllPlayers() {
    _playerNames.clear();
    _clampRoleCounts();
    _persistPreferences();
    notifyListeners();
  }

  /// Saves current player group (up to 3 groups).
  String? saveCurrentPlayerGroup(String rawName) {
    final name = rawName.trim();
    if (name.isEmpty) return 'اسم المجموعة ما ينجمش يكون فارغ.';
    if (_playerNames.isEmpty) return 'ما فما حتى لاعب في المجموعة الحالية.';

    final existingIndex = _savedPlayerGroups.indexWhere((g) => g.name == name);
    if (existingIndex < 0 && _savedPlayerGroups.length >= 3) {
      return 'أقصى حد هو 3 مجموعات محفوظة.';
    }

    final group = PlayerGroup(name: name, players: List.unmodifiable(_playerNames));
    if (existingIndex >= 0) {
      _savedPlayerGroups[existingIndex] = group;
    } else {
      _savedPlayerGroups.add(group);
    }

    _persistPreferences();
    notifyListeners();
    return null;
  }

  /// Loads a saved player group into active setup.
  void loadPlayerGroup(PlayerGroup group) {
    _playerNames
      ..clear()
      ..addAll(group.players);
    _clampRoleCounts();
    _persistPreferences();
    notifyListeners();
  }

  /// Deletes a saved player group by name.
  void deletePlayerGroup(String name) {
    _savedPlayerGroups.removeWhere((g) => g.name == name);
    _persistPreferences();
    notifyListeners();
  }

  /// Updates a saved player group's name.
  String? updatePlayerGroup(String oldName, String newName) {
    final name = newName.trim();
    if (name.isEmpty) return 'اسم المجموعة ما ينجمش يكون فارغ.';

    final index = _savedPlayerGroups.indexWhere((g) => g.name == oldName);
    if (index < 0) return 'المجموعة مش موجودة.';

    if (oldName != name && _savedPlayerGroups.any((g) => g.name == name)) {
      return 'اسم المجموعة هذا موجود من قبل.';
    }

    _savedPlayerGroups[index] = _savedPlayerGroups[index].copyWith(name: name);
    _persistPreferences();
    notifyListeners();
    return null;
  }

  void setUndercoverCount(int count) {
    final maxForUndercover =
        (Game.maxOutsidersFor(_playerNames.length) - _mrWhiteCount).clamp(0, Game.maxPlayers);
    final minForUndercover = _mrWhiteCount == 0 ? 1 : 0;
    _undercoverCount = count.clamp(minForUndercover, maxForUndercover);
    _persistPreferences();
    notifyListeners();
  }

  void setMrWhiteCount(int count) {
    final maxForMrWhite =
        (Game.maxOutsidersFor(_playerNames.length) - _undercoverCount).clamp(0, Game.maxPlayers);
    final minForMrWhite = _undercoverCount == 0 ? 1 : 0;
    _mrWhiteCount = count.clamp(minForMrWhite, maxForMrWhite);
    _persistPreferences();
    notifyListeners();
  }

  /// Toggles an optional [SpecialRole], enforcing its minimum player count.
  /// Returns an Arabic error message if it cannot be enabled, otherwise `null`.
  String? toggleSpecialRole(SpecialRole role) {
    if (_enabledSpecialRoles.contains(role)) {
      _enabledSpecialRoles.remove(role);
      _persistPreferences();
      notifyListeners();
      return null;
    }
    final minPlayers = role.info.minPlayers;
    if (_playerNames.length < minPlayers) {
      return '${role.info.name} تتطلب على الأقل $minPlayers لاعبين.';
    }
    _enabledSpecialRoles.add(role);
    _persistPreferences();
    notifyListeners();
    return null;
  }

  /// Adds a player-created pair after validating uniqueness and reversals
  /// against both custom entries and all built-in packs.
  String? addCustomPair(WordEntry entry) {
    final candidate = [
      ..._customEntries,
      entry,
    ];
    final error = _validateCustomCandidate(candidate);
    if (error != null) return error;

    _customEntries.add(entry);
    _selectedPackIds.add(customPackId);
    _persistCustomEntries();
    _persistPreferences();
    notifyListeners();
    return null;
  }

  /// Updates a player-created pair at [index] after validating it.
  String? updateCustomPair(int index, WordEntry entry) {
    if (index < 0 || index >= _customEntries.length) return 'الزوج مش موجود.';
    final candidate = List<WordEntry>.from(_customEntries);
    candidate[index] = entry;
    final error = _validateCustomCandidate(candidate);
    if (error != null) return error;

    _customEntries[index] = entry;
    _persistCustomEntries();
    notifyListeners();
    return null;
  }

  /// Deletes a player-created pair at [index].
  void removeCustomPair(int index) {
    if (index < 0 || index >= _customEntries.length) return;
    _customEntries.removeAt(index);
    if (_customEntries.isEmpty) {
      _selectedPackIds.remove(customPackId);
      _ensureValidSelection();
      _persistPreferences();
    }
    _persistCustomEntries();
    notifyListeners();
  }

  /// Deletes all player-created custom pairs.
  void clearAllCustomPairs() {
    _customEntries.clear();
    _selectedPackIds.remove(customPackId);
    _ensureValidSelection();
    _persistCustomEntries();
    _persistPreferences();
    notifyListeners();
  }

  /// Starts a fresh game using the configured players, role counts, and selected packs.
  /// Returns an Arabic error message if starting fails, otherwise `null`.
  String? startNewGame({Random? random}) {
    final pool = activeWordPacks.expand((pack) => pack.entries).toList();
    if (pool.isEmpty) {
      return 'اختار حزمة كلمات وحدة على الأقل.';
    }

    final rng = random ?? Random();
    final entry = _pickNextWordEntry(pool, rng);

    try {
      final eligibleSpecials = _enabledSpecialRoles
          .where((r) => _playerNames.length >= r.info.minPlayers)
          .toSet();
      final game = Game.start(
        playerNames: _playerNames,
        wordPair: entry.toWordPair(),
        undercoverCount: _undercoverCount,
        mrWhiteCount: _mrWhiteCount,
        enabledSpecialRoles: eligibleSpecials,
        random: rng,
      );
      _activeGame = game;
      _playerColorIndexById
        ..clear()
        ..addEntries([
          for (var i = 0; i < game.players.length; i++)
            MapEntry(game.players[i].id, i),
        ]);
      notifyListeners();
      return null;
    } on ArgumentError catch (e) {
      return e.message?.toString() ?? 'الإعدادات غير صالحة.';
    }
  }

  /// Replays with the same players and role counts and a fresh word pair.
  String? replayGame({Random? random}) {
    return startNewGame(random: random);
  }

  void clearActiveGame() {
    _activeGame = null;
    notifyListeners();
  }

  Player? claimRevealCard(int cardIndex) {
    final player = _activeGame?.claimRevealCard(cardIndex);
    notifyListeners();
    return player;
  }

  void advanceReveal() {
    _activeGame?.advanceReveal();
    notifyListeners();
  }

  /// Publicly declares that [playerId] forgot their word so only they can view their card.
  Player? recordWordPeek(String playerId) {
    final player = _activeGame?.recordWordPeek(playerId);
    notifyListeners();
    return player;
  }

  void shuffleSpeakingOrder() {
    _activeGame?.shuffleSpeakingOrder();
    notifyListeners();
  }

  void startVoting() {
    _activeGame?.startVoting();
    notifyListeners();
  }

  void eliminatePlayer(String playerId) {
    _activeGame?.eliminatePlayer(playerId);
    notifyListeners();
  }

  void declareTie() {
    _activeGame?.declareTie();
    notifyListeners();
  }

  void goddessResolveTie(String targetPlayerId) {
    _activeGame?.goddessResolveTie(targetPlayerId);
    notifyListeners();
  }

  FalafelEffect? giveFalafel(String targetPlayerId) {
    final effect = _activeGame?.giveFalafel(targetPlayerId);
    notifyListeners();
    return effect;
  }

  void resolveRevengerTarget(String targetPlayerId) {
    _activeGame?.resolveRevengerTarget(targetPlayerId);
    notifyListeners();
  }

  void skipRevengerTarget() {
    _activeGame?.skipRevengerTarget();
    notifyListeners();
  }

  void resolveBoomerangTarget(String voterPlayerId) {
    _activeGame?.resolveBoomerangTarget(voterPlayerId);
    notifyListeners();
  }

  bool submitMrWhiteGuess(String guess) {
    final result = _activeGame?.submitMrWhiteGuess(guess) ?? false;
    notifyListeners();
    return result;
  }

  void skipMrWhiteGuess() {
    _activeGame?.skipMrWhiteGuess();
    notifyListeners();
  }

  void _persistCustomEntries() {
    unawaited(_storage.saveCustomEntries(List.unmodifiable(_customEntries)));
  }

  void _persistPreferences() {
    unawaited(
      _storage.savePreferences(
        StoredPreferences(
          adultModeOptedIn: _adultModeOptedIn,
          isDarkMode: _isDarkMode,
          soundEnabled: _soundEnabled,
          selectedMode: _selectedMode,
          selectedPackIds: Set.unmodifiable(_selectedPackIds),
          playerNames: List.unmodifiable(_playerNames),
          savedPlayerGroups: List.unmodifiable(_savedPlayerGroups),
          undercoverCount: _undercoverCount,
          mrWhiteCount: _mrWhiteCount,
          enabledSpecialRoles: Set.unmodifiable(_enabledSpecialRoles),
          lastSyncCheckAt: _lastSyncCheckAt,
        ),
      ),
    );
  }

  WordEntry _pickNextWordEntry(List<WordEntry> pool, Random rng) {
    final unused = pool.where((e) => !_recentlyUsedKeys.contains(_entryKey(e))).toList();
    final candidates = unused.isNotEmpty ? unused : pool;
    if (unused.isEmpty) {
      _recentlyUsedKeys.clear();
    }
    final chosen = candidates[rng.nextInt(candidates.length)];
    _recentlyUsedKeys.add(_entryKey(chosen));
    return chosen;
  }

  String _entryKey(WordEntry entry) =>
      '${canonicalWordKey(entry.civil)}||${canonicalWordKey(entry.undercover)}';

  String? _validateCustomCandidate(List<WordEntry> entries) {
    final candidatePack = WordPack(
      id: customPackId,
      name: 'كلماتي الخاصة',
      mode: PackMode.simple,
      version: 1,
      entries: entries,
    );
    final result = PackValidator.validateCatalog([
      ..._allBuiltInPacks,
      candidatePack,
    ]);
    if (result.isValid) return null;

    final customError = result.errors.firstWhere(
      (e) => e.packId == customPackId,
      orElse: () => result.errors.first,
    );
    return switch (customError.code) {
      PackErrorCode.emptyCivilWord => 'اكتب كلمة المدنيين.',
      PackErrorCode.emptyUndercoverWord => 'اكتب كلمة الدخيل.',
      PackErrorCode.identicalWords => 'الكلمتين لازم يكونوا مختلفين.',
      PackErrorCode.duplicatePair => 'الزوج هذا موجود قبل.',
      PackErrorCode.reversedPair => 'الزوج هذا موجود بالعكس قبل.',
      _ => customError.message,
    };
  }

  void _clampRoleCounts() {
    final maxTotal = Game.maxOutsidersFor(_playerNames.length);
    while (_undercoverCount + _mrWhiteCount > maxTotal) {
      if (_mrWhiteCount > 0) {
        _mrWhiteCount--;
      } else if (_undercoverCount > 0) {
        _undercoverCount--;
      }
    }
    if (_undercoverCount + _mrWhiteCount < 1 && maxTotal >= 1) {
      _undercoverCount = 1;
    }
    _enabledSpecialRoles
        .removeWhere((role) => _playerNames.length < role.info.minPlayers);
  }

  void _ensureValidSelection() {
    final packsInMode = builtInPacksForMode(_selectedMode);
    final validIds = {
      ...packsInMode.map((p) => p.id),
      if (_customEntries.isNotEmpty) customPackId,
    };

    final hasValidSelected = _selectedPackIds.any(validIds.contains);
    if (!hasValidSelected && packsInMode.isNotEmpty) {
      _selectedPackIds.add(packsInMode.first.id);
    }
  }
}

/// Cumulative score entry for a player across game rounds.
class PlayerScore {
  const PlayerScore({
    required this.name,
    this.totalPoints = 0,
    this.wins = 0,
    this.gamesPlayed = 0,
    this.civilianWins = 0,
    this.undercoverWins = 0,
    this.mrWhiteWins = 0,
    this.lastRoundPoints = 0,
  });

  final String name;
  final int totalPoints;
  final int wins;
  final int gamesPlayed;
  final int civilianWins;
  final int undercoverWins;
  final int mrWhiteWins;
  final int lastRoundPoints;

  PlayerScore copyWith({
    int? totalPoints,
    int? wins,
    int? gamesPlayed,
    int? civilianWins,
    int? undercoverWins,
    int? mrWhiteWins,
    int? lastRoundPoints,
  }) {
    return PlayerScore(
      name: name,
      totalPoints: totalPoints ?? this.totalPoints,
      wins: wins ?? this.wins,
      gamesPlayed: gamesPlayed ?? this.gamesPlayed,
      civilianWins: civilianWins ?? this.civilianWins,
      undercoverWins: undercoverWins ?? this.undercoverWins,
      mrWhiteWins: mrWhiteWins ?? this.mrWhiteWins,
      lastRoundPoints: lastRoundPoints ?? this.lastRoundPoints,
    );
  }
}
