import 'dart:math';

import 'special_roles.dart';

export 'special_roles.dart';

/// The secret role assigned to each player for a round.
enum Role {
  /// Receives the majority secret word.
  civil,

  /// Receives a close but different secret word.
  undercover,

  /// Receives no word and tries to blend in or guess the civil word if voted out.
  mrWhite,
}

/// The outcome once a game reaches [GamePhase.finished].
enum Winner {
  /// All infiltrators and Mr. White players were eliminated.
  civilians,

  /// Only one (or zero) civilians remain while at least one outsider is alive.
  outsiders,

  /// An eliminated Mr. White correctly guessed the civil word.
  mrWhite,
}

/// The current phase of the game loop.
enum GamePhase {
  /// Players pass the phone around and privately reveal their word.
  reveal,

  /// Living players give clues in speaking order before voting.
  discussion,

  /// The group selects a living player to eliminate or declares a tie.
  vote,

  /// An eliminated Mr. White gets one last chance to guess the civil word.
  mrWhiteGuess,

  /// An eliminated Revenger selects one living player to eliminate with them.
  revengerTarget,

  /// A Boomerang bounced the vote back; select the voter to eliminate instead.
  boomerangTarget,

  /// The game has ended and [Game.winner] is set.
  finished,
}

/// A pair of related secret words for a game.
class WordPair {
  const WordPair({
    required this.civil,
    required this.undercover,
    this.civilArabizi,
    this.undercoverArabizi,
  });

  /// Secret word shown to civilians (Arabic).
  final String civil;

  /// Secret word shown to undercover players (Arabic).
  final String undercover;

  /// Optional Arabizi rendering of [civil].
  final String? civilArabizi;

  /// Optional Arabizi rendering of [undercover].
  final String? undercoverArabizi;

  /// Throws an [ArgumentError] if either word is blank or both normalize to the same word.
  void validate() {
    final civilNorm = normalizeArabicWord(civil);
    final undercoverNorm = normalizeArabicWord(undercover);
    if (civilNorm.isEmpty) {
      throw ArgumentError.value(civil, 'civil', 'Civil word must not be empty.');
    }
    if (undercoverNorm.isEmpty) {
      throw ArgumentError.value(
        undercover,
        'undercover',
        'Undercover word must not be empty.',
      );
    }
    if (civilNorm == undercoverNorm) {
      throw ArgumentError(
        'Civil word and undercover word must be different.',
      );
    }
  }
}

/// Immutable state for a single player in a [Game].
class Player {
  const Player({
    required this.id,
    required this.name,
    required this.role,
    this.word,
    this.arabizi,
    this.isEliminated = false,
    this.eliminatedInRound,
  });

  /// Stable identifier unique within a [Game].
  final String id;

  /// Display name entered during setup.
  final String name;

  /// Secret role assigned for this game.
  final Role role;

  /// Secret word shown to this player, or `null` for [Role.mrWhite].
  final String? word;

  /// Optional Arabizi version of [word], or `null` if unavailable or [Role.mrWhite].
  final String? arabizi;

  /// Whether this player has been voted out.
  final bool isEliminated;

  /// The 1-based round in which this player was eliminated, or `null` if still alive.
  final int? eliminatedInRound;

  /// Whether this player is still active in the game.
  bool get isAlive => !isEliminated;

  /// Returns a copy of this player with updated elimination fields.
  Player copyWith({
    bool? isEliminated,
    int? eliminatedInRound,
  }) {
    return Player(
      id: id,
      name: name,
      role: role,
      word: word,
      arabizi: arabizi,
      isEliminated: isEliminated ?? this.isEliminated,
      eliminatedInRound: eliminatedInRound ?? this.eliminatedInRound,
    );
  }
}

/// Immutable record of the outcome of a completed voting round.
class RoundRecord {
  const RoundRecord({
    required this.round,
    required this.wasTie,
    this.eliminatedPlayerId,
    this.eliminatedRole,
    this.mrWhiteGuess,
    this.mrWhiteGuessCorrect,
  });

  /// The 1-based round number.
  final int round;

  /// Whether voting ended in a tie with no elimination.
  final bool wasTie;

  /// The ID of the eliminated player, or `null` on a tie.
  final String? eliminatedPlayerId;

  /// The role of the eliminated player, or `null` on a tie.
  final Role? eliminatedRole;

  /// The guess submitted by Mr. White, if Mr. White was eliminated and submitted one.
  final String? mrWhiteGuess;

  /// Whether [mrWhiteGuess] matched the civil word, if Mr. White guessed.
  final bool? mrWhiteGuessCorrect;
}

final RegExp _arabicDiacriticsAndTatweel = RegExp(
  r'[\u0610-\u061A\u0640\u064B-\u065F\u0670\u06D6-\u06ED]',
);
final RegExp _punctuation = RegExp(r'''[.,!?;:؟،"'`()\[\]{}\-_–—]''');
final RegExp _whitespace = RegExp(r'\s+');

/// Normalizes Arabic (and optional Arabizi/Latin) text for tolerant comparison.
///
/// - Trims and collapses whitespace
/// - Lowercases Latin letters
/// - Strips Arabic diacritics (tashkeel), tatweel (kashida), and common punctuation
/// - Normalizes Alef variants (`أ`, `إ`, `آ`, `ٱ` -> `ا`)
/// - Normalizes Ya / Alef Maksura (`ى`, `ی` -> `ي`) and Kaf (`ک` -> `ك`)
/// - Normalizes Ta Marbuta (`ة` -> `ه`)
/// - Normalizes Hamza carriers (`ؤ` -> `و`, `ئ` -> `ي`)
String normalizeArabicWord(String input) {
  var result = input.trim().toLowerCase();
  result = result.replaceAll(_arabicDiacriticsAndTatweel, '');
  result = result.replaceAll(_punctuation, ' ');

  final buffer = StringBuffer();
  for (final rune in result.runes) {
    switch (rune) {
      case 0x0622: // آ
      case 0x0623: // أ
      case 0x0625: // إ
      case 0x0671: // ٱ
        buffer.writeCharCode(0x0627); // ا
      case 0x0649: // ى
      case 0x06CC: // ی
      case 0x0626: // ئ
        buffer.writeCharCode(0x064A); // ي
      case 0x0629: // ة
        buffer.writeCharCode(0x0647); // ه
      case 0x0624: // ؤ
        buffer.writeCharCode(0x0648); // و
      case 0x06A9: // ک
        buffer.writeCharCode(0x0643); // ك
      default:
        buffer.writeCharCode(rune);
    }
  }

  return buffer.toString().replaceAll(_whitespace, ' ').trim();
}

/// Strips a leading Arabic definite article `ال` when the remaining stem
/// has at least 2 characters (so short words are not mangled).
String _stripLeadingDefiniteArticle(String normalized) {
  if (normalized.startsWith('ال') && normalized.length >= 4) {
    return normalized.substring(2);
  }
  return normalized;
}

/// Returns `true` if [guess] matches [pair]'s civil word (Arabic or optional Arabizi)
/// tolerating Arabic spelling variants and an optional leading `ال`.
bool isMrWhiteGuessCorrect(String guess, WordPair pair) {
  final guessNorm = normalizeArabicWord(guess);
  if (guessNorm.isEmpty) return false;

  final targets = <String>[
    normalizeArabicWord(pair.civil),
    if (pair.civilArabizi != null && pair.civilArabizi!.trim().isNotEmpty)
      normalizeArabicWord(pair.civilArabizi!),
  ];

  final guessNoAl = _stripLeadingDefiniteArticle(guessNorm);

  for (final target in targets) {
    if (target.isEmpty) continue;
    if (guessNorm == target) return true;

    final targetNoAl = _stripLeadingDefiniteArticle(target);
    if (guessNoAl == targetNoAl) return true;
  }

  return false;
}

/// Pure Dart state machine for the Derja Secret Word Game.
///
/// Rules implemented:
/// 1. 3 to 12 players, at least 1 outsider, and at least 2 civilians.
/// 2. Random role assignment (civilians, undercover infiltrators, Mr. White).
/// 3. Secret reveal turn-by-turn.
/// 4. Discussion round with living speaking order (optional Mr. White first-speaker guard in round 1).
/// 5. Voting to eliminate one living player, or declaring a tie (no elimination).
/// 6. An eliminated Mr. White gets one chance to guess the civil word; a correct guess wins immediately.
/// 7. Civilians win when all infiltrators and Mr. White are eliminated.
///    Outsiders win when only one (or zero) civilians remain.
class Game {
  Game._({
    String? id,
    required List<Player> players,
    required List<int> cardToPlayerIndex,
    required this.wordPair,
    required this.undercoverCount,
    required this.mrWhiteCount,
    required this.avoidMrWhiteFirstInRound1,
    required Set<SpecialRole> enabledSpecialRoles,
    required Map<String, List<SpecialRole>> specialRolesByPlayerId,
    required String? goddessPlayerId,
    required List<String> loverIds,
    required String? revengerPlayerId,
    required List<String> duelistIds,
    required String? ghostPlayerId,
    required String? falafelVendorPlayerId,
    required String? boomerangPlayerId,
    required String? joyFoolPlayerId,
    required this._random,
  })  : id = id ?? 'game_${DateTime.now().microsecondsSinceEpoch}_${_random.nextInt(10000)}',
        _players = players,
        _cardToPlayerIndex = cardToPlayerIndex,
        _claimedPlayerIdByCard = List<String?>.filled(players.length, null),
        _enabledSpecialRoles = Set.unmodifiable(enabledSpecialRoles),
        _specialRolesByPlayerId = specialRolesByPlayerId,
        _goddessPlayerId = goddessPlayerId,
        _loverIds = loverIds,
        _revengerPlayerId = revengerPlayerId,
        _duelistIds = duelistIds,
        _ghostPlayerId = ghostPlayerId,
        _falafelVendorPlayerId = falafelVendorPlayerId,
        _boomerangPlayerId = boomerangPlayerId,
        _joyFoolPlayerId = joyFoolPlayerId;

  /// Creates and starts a new game by randomly assigning roles to [playerNames].
  ///
  /// Throws [ArgumentError] if setup constraints are violated.
  factory Game.start({
    required List<String> playerNames,
    required WordPair wordPair,
    int undercoverCount = 1,
    int mrWhiteCount = 0,
    bool avoidMrWhiteFirstInRound1 = true,
    Set<SpecialRole> enabledSpecialRoles = const {},
    Random? random,
  }) {
    final trimmedNames = playerNames.map((n) => n.trim()).toList();
    if (trimmedNames.length < minPlayers || trimmedNames.length > maxPlayers) {
      throw ArgumentError(
        'Player count must be between $minPlayers and $maxPlayers (got ${trimmedNames.length}).',
      );
    }
    if (trimmedNames.any((n) => n.isEmpty)) {
      throw ArgumentError('Player names must not be empty.');
    }
    if (undercoverCount < 0) {
      throw ArgumentError.value(
        undercoverCount,
        'undercoverCount',
        'Must be non-negative.',
      );
    }
    if (mrWhiteCount < 0) {
      throw ArgumentError.value(
        mrWhiteCount,
        'mrWhiteCount',
        'Must be non-negative.',
      );
    }

    final totalOutsiders = undercoverCount + mrWhiteCount;
    if (totalOutsiders < 1) {
      throw ArgumentError('At least one outsider (undercover or Mr. White) is required.');
    }

    final maxAllowedOutsiders = maxOutsidersFor(trimmedNames.length);
    if (totalOutsiders > maxAllowedOutsiders) {
      throw ArgumentError(
        'Too many outsiders ($totalOutsiders) for ${trimmedNames.length} players; '
        'at least $minCivilians civilians are required (max $maxAllowedOutsiders outsiders).',
      );
    }

    for (final special in enabledSpecialRoles) {
      final minRequired = special.info.minPlayers;
      if (trimmedNames.length < minRequired) {
        throw ArgumentError(
          'Special role "${special.name}" requires at least $minRequired players '
          '(got ${trimmedNames.length}).',
        );
      }
    }

    wordPair.validate();

    final rng = random ?? Random();
    final civilCount = trimmedNames.length - totalOutsiders;

    final roles = <Role>[
      for (var i = 0; i < civilCount; i++) Role.civil,
      for (var i = 0; i < undercoverCount; i++) Role.undercover,
      for (var i = 0; i < mrWhiteCount; i++) Role.mrWhite,
    ]..shuffle(rng);

    final players = <Player>[
      for (var i = 0; i < trimmedNames.length; i++)
        Player(
          id: 'p$i',
          name: trimmedNames[i],
          role: roles[i],
          word: switch (roles[i]) {
            Role.civil => wordPair.civil.trim(),
            Role.undercover => wordPair.undercover.trim(),
            Role.mrWhite => null,
          },
          arabizi: switch (roles[i]) {
            Role.civil => wordPair.civilArabizi?.trim(),
            Role.undercover => wordPair.undercoverArabizi?.trim(),
            Role.mrWhite => null,
          },
        ),
    ];

    // Assign optional special roles across player IDs.
    final specialByPlayer = <String, List<SpecialRole>>{
      for (final p in players) p.id: <SpecialRole>[],
    };

    final singlePool = [for (final p in players) p.id]..shuffle(rng);
    var singleCursor = 0;
    String nextSinglePlayerId() {
      final id = singlePool[singleCursor % singlePool.length];
      singleCursor++;
      return id;
    }

    String? goddessId;
    String? revengerId;
    String? ghostId;
    String? falafelId;
    String? boomerangId;
    String? joyFoolId;
    var loverIds = <String>[];
    var duelistIds = <String>[];

    void addSpecial(String id, SpecialRole role) {
      final list = specialByPlayer[id]!;
      if (!list.contains(role)) list.add(role);
    }

    if (enabledSpecialRoles.contains(SpecialRole.goddessOfJustice)) {
      goddessId = nextSinglePlayerId();
      addSpecial(goddessId, SpecialRole.goddessOfJustice);
    }
    if (enabledSpecialRoles.contains(SpecialRole.revenger)) {
      revengerId = nextSinglePlayerId();
      addSpecial(revengerId, SpecialRole.revenger);
    }
    if (enabledSpecialRoles.contains(SpecialRole.ghost)) {
      ghostId = nextSinglePlayerId();
      addSpecial(ghostId, SpecialRole.ghost);
    }
    if (enabledSpecialRoles.contains(SpecialRole.falafelVendor)) {
      falafelId = nextSinglePlayerId();
      addSpecial(falafelId, SpecialRole.falafelVendor);
    }
    if (enabledSpecialRoles.contains(SpecialRole.boomerang)) {
      boomerangId = nextSinglePlayerId();
      addSpecial(boomerangId, SpecialRole.boomerang);
    }
    if (enabledSpecialRoles.contains(SpecialRole.joyFool)) {
      joyFoolId = nextSinglePlayerId();
      addSpecial(joyFoolId, SpecialRole.joyFool);
    }
    if (enabledSpecialRoles.contains(SpecialRole.lovers)) {
      final pairPool = [for (final p in players) p.id]..shuffle(rng);
      loverIds = [pairPool[0], pairPool[1]];
      addSpecial(loverIds[0], SpecialRole.lovers);
      addSpecial(loverIds[1], SpecialRole.lovers);
    }
    if (enabledSpecialRoles.contains(SpecialRole.duelists)) {
      final pairPool = [for (final p in players) p.id]..shuffle(rng);
      duelistIds = [pairPool[0], pairPool[1]];
      addSpecial(duelistIds[0], SpecialRole.duelists);
      addSpecial(duelistIds[1], SpecialRole.duelists);
    }

    final cardToPlayerIndex = List<int>.generate(trimmedNames.length, (i) => i)
      ..shuffle(rng);

    return Game._(
      players: players,
      cardToPlayerIndex: cardToPlayerIndex,
      wordPair: wordPair,
      undercoverCount: undercoverCount,
      mrWhiteCount: mrWhiteCount,
      avoidMrWhiteFirstInRound1: avoidMrWhiteFirstInRound1,
      enabledSpecialRoles: enabledSpecialRoles,
      specialRolesByPlayerId: specialByPlayer,
      goddessPlayerId: goddessId,
      loverIds: loverIds,
      revengerPlayerId: revengerId,
      duelistIds: duelistIds,
      ghostPlayerId: ghostId,
      falafelVendorPlayerId: falafelId,
      boomerangPlayerId: boomerangId,
      joyFoolPlayerId: joyFoolId,
      random: rng,
    );
  }

  /// Minimum supported players.
  static const int minPlayers = 3;

  /// Maximum supported players.
  static const int maxPlayers = 12;

  /// Minimum civilians required at the start of a game.
  static const int minCivilians = 2;

  /// Returns the maximum total outsiders (undercover + Mr. White) allowed for [playerCount].
  static int maxOutsidersFor(int playerCount) {
    final maxAllowed = playerCount - minCivilians;
    return maxAllowed < 0 ? 0 : maxAllowed;
  }

  /// Unique identifier for this game session.
  final String id;

  final List<Player> _players;
  final List<int> _cardToPlayerIndex;
  final List<String?> _claimedPlayerIdByCard;
  final Map<String, int> _wordPeekCounts = {};
  final Set<SpecialRole> _enabledSpecialRoles;
  final Map<String, List<SpecialRole>> _specialRolesByPlayerId;
  final Map<String, int> _bonusPoints = {};
  final List<String> _latestEvents = [];
  final Random _random;
  final List<RoundRecord> _history = [];
  List<Player> _speakingOrder = const [];

  String? _goddessPlayerId;
  List<String> _loverIds;
  bool _loversRevealed = false;
  String? _mrMemePlayerId;
  String? _revengerPlayerId;
  String? _pendingRevengerId;
  String? _pendingRevengerAfterMrWhiteId;
  List<String> _duelistIds;
  bool _duelistsResolved = false;
  String? _ghostPlayerId;
  String? _falafelVendorPlayerId;
  String? _falafelTargetId;
  FalafelEffect? _falafelEffectThisRound;
  String? _boomerangPlayerId;
  bool _boomerangUsed = false;
  String? _pendingBoomerangId;
  String? _joyFoolPlayerId;
  String? _firstEliminatedPlayerId;

  /// The word pair used for this game.
  final WordPair wordPair;

  /// Number of undercover infiltrators configured for this game.
  final int undercoverCount;

  /// Number of Mr. White players configured for this game.
  final int mrWhiteCount;

  /// Whether round 1 avoids putting Mr. White as the very first speaker.
  final bool avoidMrWhiteFirstInRound1;

  GamePhase _phase = GamePhase.reveal;
  int _round = 1;
  int _currentRevealIndex = 0;
  int? _currentPlayerClaimedCardIndex;
  String? _lastWordPeekPlayerId;
  Winner? _winner;
  String? _lastEliminatedPlayerId;
  bool _lastEventWasTie = false;
  String? _pendingMrWhiteId;
  String? _lastMrWhiteGuess;
  bool? _mrWhiteGuessWasCorrect;

  /// All players in setup order.
  List<Player> get players => List.unmodifiable(_players);

  /// Living players in setup order.
  List<Player> get livingPlayers =>
      List.unmodifiable(_players.where((p) => p.isAlive));

  /// Eliminated players in setup order.
  List<Player> get eliminatedPlayers =>
      List.unmodifiable(_players.where((p) => p.isEliminated));

  /// Current speaking order for the active round.
  List<Player> get speakingOrder => List.unmodifiable(_speakingOrder);

  /// History of completed voting rounds.
  List<RoundRecord> get history => List.unmodifiable(_history);

  /// Current game phase.
  GamePhase get phase => _phase;

  /// Current 1-based round number.
  int get round => _round;

  /// 0-based index into [players] during [GamePhase.reveal].
  int get currentRevealIndex => _currentRevealIndex;

  /// The player whose turn it is to reveal their secret word, or `null` after reveal ends.
  Player? get currentRevealPlayer =>
      _phase == GamePhase.reveal && _currentRevealIndex < _players.length
          ? _players[_currentRevealIndex]
          : null;

  /// Total number of face-down mystery cards in the reveal phase (one per player).
  int get cardCount => _players.length;

  /// The 0-based card index claimed by [currentRevealPlayer], or `null` if they haven't picked yet.
  int? get currentPlayerClaimedCardIndex =>
      _phase == GamePhase.reveal ? _currentPlayerClaimedCardIndex : null;

  /// Whether [currentRevealPlayer] has already picked a card for this turn.
  bool get hasCurrentPlayerClaimedCard => currentPlayerClaimedCardIndex != null;

  /// Whether the card at [cardIndex] has already been claimed by a player.
  bool isCardClaimed(int cardIndex) {
    _requireValidCardIndex(cardIndex);
    return _claimedPlayerIdByCard[cardIndex] != null;
  }

  /// Returns the player who claimed card [cardIndex], or `null` if unclaimed.
  Player? cardOwner(int cardIndex) {
    _requireValidCardIndex(cardIndex);
    final ownerId = _claimedPlayerIdByCard[cardIndex];
    if (ownerId == null) return null;
    return _findPlayerOrNull(ownerId);
  }

  /// Snapshot of all mystery card owners in card index order (`null` means unclaimed).
  List<Player?> get cardOwners => List.unmodifiable([
        for (var i = 0; i < _claimedPlayerIdByCard.length; i++) cardOwner(i),
      ]);

  /// Assigns the unclaimed mystery card at [cardIndex] to [currentRevealPlayer].
  ///
  /// The card's hidden role/word is swapped into [currentRevealPlayer] while
  /// preserving the exact overall role counts and bijection of remaining cards.
  Player claimRevealCard(int cardIndex) {
    _requirePhase(GamePhase.reveal, 'claimRevealCard');
    _requireValidCardIndex(cardIndex);

    if (_currentPlayerClaimedCardIndex != null) {
      throw StateError(
        'Current player has already claimed card $_currentPlayerClaimedCardIndex.',
      );
    }
    if (_claimedPlayerIdByCard[cardIndex] != null) {
      throw StateError('Card $cardIndex has already been claimed.');
    }

    final currentIdx = _currentRevealIndex;
    final targetIdx = _cardToPlayerIndex[cardIndex];

    if (targetIdx != currentIdx) {
      final currentPlayer = _players[currentIdx];
      final targetPlayer = _players[targetIdx];

      _players[currentIdx] = Player(
        id: currentPlayer.id,
        name: currentPlayer.name,
        role: targetPlayer.role,
        word: targetPlayer.word,
        arabizi: targetPlayer.arabizi,
        isEliminated: currentPlayer.isEliminated,
        eliminatedInRound: currentPlayer.eliminatedInRound,
      );
      _players[targetIdx] = Player(
        id: targetPlayer.id,
        name: targetPlayer.name,
        role: currentPlayer.role,
        word: currentPlayer.word,
        arabizi: currentPlayer.arabizi,
        isEliminated: targetPlayer.isEliminated,
        eliminatedInRound: targetPlayer.eliminatedInRound,
      );

      final otherCardIndex = _cardToPlayerIndex.indexOf(currentIdx);
      _cardToPlayerIndex[otherCardIndex] = targetIdx;
      _cardToPlayerIndex[cardIndex] = currentIdx;

      // Also swap all special roles so each secret identity stays tied to its card!
      final idA = currentPlayer.id;
      final idB = targetPlayer.id;
      final tempSpecials = _specialRolesByPlayerId[idA] ?? <SpecialRole>[];
      _specialRolesByPlayerId[idA] = _specialRolesByPlayerId[idB] ?? <SpecialRole>[];
      _specialRolesByPlayerId[idB] = tempSpecials;

      _goddessPlayerId = _swapId(_goddessPlayerId, idA, idB);
      _revengerPlayerId = _swapId(_revengerPlayerId, idA, idB);
      _ghostPlayerId = _swapId(_ghostPlayerId, idA, idB);
      _falafelVendorPlayerId = _swapId(_falafelVendorPlayerId, idA, idB);
      _boomerangPlayerId = _swapId(_boomerangPlayerId, idA, idB);
      _joyFoolPlayerId = _swapId(_joyFoolPlayerId, idA, idB);
      _loverIds = [for (final id in _loverIds) _swapId(id, idA, idB)!];
      _duelistIds = [for (final id in _duelistIds) _swapId(id, idA, idB)!];
    }

    final owner = _players[currentIdx];
    _claimedPlayerIdByCard[cardIndex] = owner.id;
    _currentPlayerClaimedCardIndex = cardIndex;
    return owner;
  }

  /// The winning side once [phase] is [GamePhase.finished], otherwise `null`.
  Winner? get winner => _winner;

  /// Whether the most recent vote ended in a tie.
  bool get lastEventWasTie => _lastEventWasTie;

  /// The player eliminated in the most recent vote, or `null` if none or a tie.
  Player? get lastEliminatedPlayer {
    final id = _lastEliminatedPlayerId;
    if (id == null) return null;
    return _findPlayerOrNull(id);
  }

  /// The eliminated Mr. White player awaiting a guess during [GamePhase.mrWhiteGuess].
  Player? get pendingMrWhitePlayer {
    final id = _pendingMrWhiteId;
    if (id == null) return null;
    return _findPlayerOrNull(id);
  }

  /// The last guess text submitted by Mr. White, if any.
  String? get lastMrWhiteGuess => _lastMrWhiteGuess;

  /// Whether [lastMrWhiteGuess] was correct, if a guess was submitted.
  bool? get mrWhiteGuessWasCorrect => _mrWhiteGuessWasCorrect;

  /// How many times the player with [playerId] declared they forgot their word and re-checked it.
  int wordPeekCountFor(String playerId) => _wordPeekCounts[playerId] ?? 0;

  /// Whether the player with [playerId] has ever declared they forgot their word.
  bool hasPlayerPeekedWord(String playerId) => wordPeekCountFor(playerId) > 0;

  /// Active special roles enabled for this game.
  Set<SpecialRole> get enabledSpecialRoles => _enabledSpecialRoles;

  /// Secret/public special roles assigned to the player with [playerId].
  List<SpecialRole> specialRolesFor(String playerId) =>
      List.unmodifiable(_specialRolesByPlayerId[playerId] ?? const []);

  /// Whether [playerId] holds [role].
  bool playerHasSpecialRole(String playerId, SpecialRole role) =>
      (_specialRolesByPlayerId[playerId] ?? const []).contains(role);

  /// The player entrusted as Goddess of Justice (breaks ties even if eliminated).
  Player? get goddessPlayer =>
      _goddessPlayerId == null ? null : _findPlayerOrNull(_goddessPlayerId!);

  /// The player possessed by Mr. Meme for the active round.
  Player? get mrMemePlayer =>
      _mrMemePlayerId == null ? null : _findPlayerOrNull(_mrMemePlayerId!);

  /// The Falafel Vendor player, if enabled.
  Player? get falafelVendorPlayer => _falafelVendorPlayerId == null
      ? null
      : _findPlayerOrNull(_falafelVendorPlayerId!);

  /// Recipient of the Falafel for the current round, if delivered.
  Player? get falafelTargetPlayer =>
      _falafelTargetId == null ? null : _findPlayerOrNull(_falafelTargetId!);

  /// Surprise effect of this round's falafel, if delivered.
  FalafelEffect? get falafelEffectThisRound => _falafelEffectThisRound;

  /// Whether the Falafel Vendor is alive and still needs to deliver a falafel this round.
  bool get isFalafelPendingThisRound {
    final vendor = falafelVendorPlayer;
    return _phase == GamePhase.discussion &&
        vendor != null &&
        vendor.isAlive &&
        _falafelTargetId == null &&
        livingPlayers.length >= 2;
  }

  /// The two secret Lovers (empty if disabled).
  List<Player> get lovers => List.unmodifiable([
        for (final id in _loverIds)
          if (_findPlayerOrNull(id) case final p?) p,
      ]);

  /// Whether the Lovers' identity has been revealed to the group (via elimination).
  bool get loversRevealed => _loversRevealed;

  /// Returns the Lover partner of [playerId], or `null` if not a Lover.
  Player? loverPartnerOf(String playerId) {
    if (_loverIds.length != 2 || !_loverIds.contains(playerId)) return null;
    final partnerId = _loverIds.firstWhere((id) => id != playerId);
    return _findPlayerOrNull(partnerId);
  }

  /// The two secret Duelists (empty if disabled).
  List<Player> get duelists => List.unmodifiable([
        for (final id in _duelistIds)
          if (_findPlayerOrNull(id) case final p?) p,
      ]);

  /// Whether the Duelists' outcome has been decided.
  bool get duelistsResolved => _duelistsResolved;

  /// Returns the Duelist opponent of [playerId], or `null` if not a Duelist.
  Player? duelistOpponentOf(String playerId) {
    if (_duelistIds.length != 2 || !_duelistIds.contains(playerId)) return null;
    final opponentId = _duelistIds.firstWhere((id) => id != playerId);
    return _findPlayerOrNull(opponentId);
  }

  /// Eliminated players who continue haunting as Ghosts (discussing and voting).
  List<Player> get activeGhosts => List.unmodifiable([
        if (_ghostPlayerId != null)
          if (_findPlayerOrNull(_ghostPlayerId!) case final g? when g.isEliminated) g,
      ]);

  /// Whether the Boomerang's one-shot vote bounce has already been spent.
  bool get boomerangUsed => _boomerangUsed;

  /// The eliminated Revenger awaiting a target pick during [GamePhase.revengerTarget].
  Player? get pendingRevengerPlayer =>
      _pendingRevengerId == null ? null : _findPlayerOrNull(_pendingRevengerId!);

  /// The Boomerang player whose bounce triggered during [GamePhase.boomerangTarget].
  Player? get pendingBoomerangPlayer => _pendingBoomerangId == null
      ? null
      : _findPlayerOrNull(_pendingBoomerangId!);

  /// Bonus/penalty points awarded by special roles (Duelists, Joy Fool, Falafel sabotage).
  Map<String, int> get bonusPoints => Map.unmodifiable(_bonusPoints);

  /// Bonus/penalty points for [playerId].
  int bonusPointsFor(String playerId) => _bonusPoints[playerId] ?? 0;

  /// Event messages generated by the most recent dramatic special-role action.
  List<String> get latestEvents => List.unmodifiable(_latestEvents);

  /// The most recent player who declared they forgot their word, if any.
  Player? get lastWordPeekPlayer {
    final id = _lastWordPeekPlayerId;
    if (id == null) return null;
    return _findPlayerOrNull(id);
  }

  /// Snapshot of all players who declared they forgot their word, with peek counts.
  Map<String, int> get wordPeekCounts => Map.unmodifiable(_wordPeekCounts);

  /// Records a public declaration that the living player with [playerId] forgot
  /// their word and is allowed to privately view only their own card again.
  Player recordWordPeek(String playerId) {
    if (_phase != GamePhase.discussion && _phase != GamePhase.vote) {
      throw StateError(
        'Cannot call recordWordPeek during phase $_phase '
        '(expected discussion or vote).',
      );
    }
    final player = _findPlayerOrNull(playerId);
    if (player == null) {
      throw ArgumentError.value(playerId, 'playerId', 'Unknown player ID.');
    }
    if (player.isEliminated) {
      throw StateError(
        'Player "${player.name}" ($playerId) is already eliminated.',
      );
    }
    _wordPeekCounts[playerId] = (_wordPeekCounts[playerId] ?? 0) + 1;
    _lastWordPeekPlayerId = playerId;
    return player;
  }

  /// Count of living civilians.
  int get livingCiviliansCount =>
      _players.where((p) => p.isAlive && p.role == Role.civil).length;

  /// Count of living undercover infiltrators.
  int get livingUndercoverCount =>
      _players.where((p) => p.isAlive && p.role == Role.undercover).length;

  /// Count of living Mr. White players.
  int get livingMrWhiteCount =>
      _players.where((p) => p.isAlive && p.role == Role.mrWhite).length;

  /// Count of all living outsiders (undercover + Mr. White).
  int get livingOutsidersCount => livingUndercoverCount + livingMrWhiteCount;

  /// Advances to the next player during [GamePhase.reveal].
  ///
  /// When the last player finishes revealing, transitions to [GamePhase.discussion]
  /// and builds the round 1 speaking order.
  void advanceReveal() {
    _requirePhase(GamePhase.reveal, 'advanceReveal');
    _currentPlayerClaimedCardIndex = null;
    _currentRevealIndex++;
    if (_currentRevealIndex >= _players.length) {
      _phase = GamePhase.discussion;
      _pickMrMemeForRound();
      _buildSpeakingOrder();
    }
  }

  /// Moves from [GamePhase.discussion] into [GamePhase.vote].
  void startVoting() {
    _requirePhase(GamePhase.discussion, 'startVoting');
    _phase = GamePhase.vote;
  }

  /// Delivers the Falafel Vendor's falafel for the active discussion round to [targetPlayerId].
  ///
  /// Randomly grants either [FalafelEffect.protection] or [FalafelEffect.sabotage].
  FalafelEffect giveFalafel(String targetPlayerId) {
    _requirePhase(GamePhase.discussion, 'giveFalafel');
    final vendor = falafelVendorPlayer;
    if (vendor == null || vendor.isEliminated) {
      throw StateError('No living Falafel Vendor is active.');
    }
    if (_falafelTargetId != null) {
      throw StateError('Falafel was already delivered this round.');
    }
    final target = _findPlayerOrNull(targetPlayerId);
    if (target == null) {
      throw ArgumentError.value(targetPlayerId, 'targetPlayerId', 'Unknown player ID.');
    }
    if (target.isEliminated || target.id == vendor.id) {
      throw StateError('Falafel must be given to another living player.');
    }

    final effect = _random.nextBool()
        ? FalafelEffect.protection
        : FalafelEffect.sabotage;
    _falafelTargetId = target.id;
    _falafelEffectThisRound = effect;
    _latestEvents
      ..clear()
      ..add(
        effect == FalafelEffect.protection
            ? '🛡️ ${vendor.name} عطى فلافل محمية لـ ${target.name}!'
            : '🌶️ ${vendor.name} عطى فلافل مخربة لـ ${target.name} (-1 نقطة لو خرج)!',
      );
    return effect;
  }

  /// Resolves a tie vote via the Goddess of Justice (even if she is eliminated).
  void goddessResolveTie(String targetPlayerId) {
    _requirePhase(GamePhase.vote, 'goddessResolveTie');
    final goddess = goddessPlayer;
    if (goddess == null) {
      throw StateError('Goddess of Justice is not enabled in this game.');
    }
    _latestEvents
      ..clear()
      ..add('⚖️ آلهة العدل (${goddess.name}) كسرت التعادل!');
    _processElimination(targetPlayerId);
  }

  /// Eliminates the living player with [playerId] during [GamePhase.vote].
  ///
  /// Special roles (Falafel protection, Boomerang bounce, Joy Fool, Duelists,
  /// Lovers chain, Ghost haunting, and Revenger) are evaluated automatically.
  void eliminatePlayer(String playerId) {
    _requirePhase(GamePhase.vote, 'eliminatePlayer');
    _latestEvents.clear();
    _processElimination(playerId);
  }

  /// Completes the Revenger's retaliation pick during [GamePhase.revengerTarget].
  void resolveRevengerTarget(String targetPlayerId) {
    _requirePhase(GamePhase.revengerTarget, 'resolveRevengerTarget');
    final revenger = pendingRevengerPlayer;
    final target = _findPlayerOrNull(targetPlayerId);
    if (target == null) {
      throw ArgumentError.value(targetPlayerId, 'targetPlayerId', 'Unknown player ID.');
    }
    if (target.isEliminated) {
      throw StateError('Player "${target.name}" is already eliminated.');
    }

    _pendingRevengerId = null;
    if (revenger != null) {
      _latestEvents.add('⚡ المنتقمة (${revenger.name}) أخذت معاها ${target.name}!');
    }

    _eliminateSinglePlayer(target.id, allowLoverChain: true);

    final primary = _lastEliminatedPlayerId == null
        ? null
        : _findPlayerOrNull(_lastEliminatedPlayerId!);
    _history.add(
      RoundRecord(
        round: _round,
        wasTie: false,
        eliminatedPlayerId: primary?.id ?? target.id,
        eliminatedRole: primary?.role ?? target.role,
      ),
    );
    _finishVoteOrAdvanceRound();
  }

  /// Skips the Revenger's retaliation pick during [GamePhase.revengerTarget].
  void skipRevengerTarget() {
    _requirePhase(GamePhase.revengerTarget, 'skipRevengerTarget');
    final revenger = pendingRevengerPlayer;
    _pendingRevengerId = null;
    _history.add(
      RoundRecord(
        round: _round,
        wasTie: false,
        eliminatedPlayerId: revenger?.id,
        eliminatedRole: revenger?.role,
      ),
    );
    _finishVoteOrAdvanceRound();
  }

  /// Bounces the Boomerang's majority vote onto [voterPlayerId] during [GamePhase.boomerangTarget].
  void resolveBoomerangTarget(String voterPlayerId) {
    _requirePhase(GamePhase.boomerangTarget, 'resolveBoomerangTarget');
    final boomerang = pendingBoomerangPlayer;
    final target = _findPlayerOrNull(voterPlayerId);
    if (target == null) {
      throw ArgumentError.value(voterPlayerId, 'voterPlayerId', 'Unknown player ID.');
    }
    if (target.isEliminated || target.id == boomerang?.id) {
      throw StateError('Boomerang must bounce onto another living player.');
    }

    _pendingBoomerangId = null;
    if (boomerang != null) {
      _latestEvents.add('🔄 البوميرانج (${boomerang.name}) ردّ التصويت على ${target.name}!');
    }
    _processElimination(
      target.id,
      allowFalafelProtection: false,
      allowBoomerangBounce: false,
    );
  }

  /// Declares a tie vote during [GamePhase.vote]. Nobody is eliminated and play advances.
  void declareTie() {
    _requirePhase(GamePhase.vote, 'declareTie');
    _latestEvents.clear();
    _lastEliminatedPlayerId = null;
    _lastEventWasTie = true;
    _pendingMrWhiteId = null;
    _lastMrWhiteGuess = null;
    _mrWhiteGuessWasCorrect = null;

    _history.add(RoundRecord(round: _round, wasTie: true));
    _advanceToNextDiscussionRound();
  }

  /// Submits Mr. White's final guess during [GamePhase.mrWhiteGuess].
  ///
  /// Returns `true` if the guess matched the civil word (ending the game with [Winner.mrWhite]).
  /// Returns `false` otherwise, then evaluates normal win conditions or advances the round.
  bool submitMrWhiteGuess(String guess) {
    _requirePhase(GamePhase.mrWhiteGuess, 'submitMrWhiteGuess');
    final mrWhiteId = _pendingMrWhiteId;
    final trimmed = guess.trim();
    final isCorrect = isMrWhiteGuessCorrect(trimmed, wordPair);

    _lastMrWhiteGuess = trimmed;
    _mrWhiteGuessWasCorrect = isCorrect;
    _pendingMrWhiteId = null;

    _history.add(
      RoundRecord(
        round: _round,
        wasTie: false,
        eliminatedPlayerId: mrWhiteId,
        eliminatedRole: Role.mrWhite,
        mrWhiteGuess: trimmed,
        mrWhiteGuessCorrect: isCorrect,
      ),
    );

    if (isCorrect) {
      _pendingRevengerAfterMrWhiteId = null;
      _winner = Winner.mrWhite;
      _phase = GamePhase.finished;
      return true;
    }

    if (_pendingRevengerAfterMrWhiteId != null && livingPlayers.isNotEmpty) {
      _pendingRevengerId = _pendingRevengerAfterMrWhiteId;
      _pendingRevengerAfterMrWhiteId = null;
      _phase = GamePhase.revengerTarget;
      final revenger = pendingRevengerPlayer;
      if (revenger != null) {
        _latestEvents.add('⚡ المنتقمة (${revenger.name}) تختار لاعب يخرج معاها!');
      }
      return false;
    }
    _pendingRevengerAfterMrWhiteId = null;

    _finishVoteOrAdvanceRound();
    return false;
  }

  /// Skips Mr. White's guess during [GamePhase.mrWhiteGuess], treated as an incorrect guess.
  void skipMrWhiteGuess() {
    _requirePhase(GamePhase.mrWhiteGuess, 'skipMrWhiteGuess');
    final mrWhiteId = _pendingMrWhiteId;

    _lastMrWhiteGuess = null;
    _mrWhiteGuessWasCorrect = false;
    _pendingMrWhiteId = null;

    _history.add(
      RoundRecord(
        round: _round,
        wasTie: false,
        eliminatedPlayerId: mrWhiteId,
        eliminatedRole: Role.mrWhite,
        mrWhiteGuessCorrect: false,
      ),
    );

    if (_pendingRevengerAfterMrWhiteId != null && livingPlayers.isNotEmpty) {
      _pendingRevengerId = _pendingRevengerAfterMrWhiteId;
      _pendingRevengerAfterMrWhiteId = null;
      _phase = GamePhase.revengerTarget;
      final revenger = pendingRevengerPlayer;
      if (revenger != null) {
        _latestEvents.add('⚡ المنتقمة (${revenger.name}) تختار لاعب يخرج معاها!');
      }
      return;
    }
    _pendingRevengerAfterMrWhiteId = null;

    _finishVoteOrAdvanceRound();
  }

  /// Evaluates victory conditions for the current living players.
  ///
  /// Returns [Winner.civilians] if no outsiders remain, [Winner.outsiders] if
  /// only one (or zero) civilians remain, or `null` if the game should continue.
  Winner? evaluateWinner() {
    if (livingOutsidersCount == 0) {
      return Winner.civilians;
    }
    if (livingCiviliansCount <= 1) {
      return Winner.outsiders;
    }
    return null;
  }

  /// Randomizes the speaking order for the active discussion phase.
  void shuffleSpeakingOrder() {
    if (_phase != GamePhase.discussion) return;
    _buildSpeakingOrder();
  }

  /// Starts a fresh game with the same player names and role counts, using [newWordPair].
  Game replay({required WordPair newWordPair, Random? random}) {
    return Game.start(
      playerNames: _players.map((p) => p.name).toList(),
      wordPair: newWordPair,
      undercoverCount: undercoverCount,
      mrWhiteCount: mrWhiteCount,
      avoidMrWhiteFirstInRound1: avoidMrWhiteFirstInRound1,
      enabledSpecialRoles: _enabledSpecialRoles,
      random: random,
    );
  }

  void _processElimination(
    String playerId, {
    bool allowFalafelProtection = true,
    bool allowBoomerangBounce = true,
  }) {
    final index = _players.indexWhere((p) => p.id == playerId);
    if (index == -1) {
      throw ArgumentError.value(playerId, 'playerId', 'Unknown player ID.');
    }
    final target = _players[index];
    if (target.isEliminated) {
      throw StateError('Player "${target.name}" ($playerId) is already eliminated.');
    }

    // 1. Falafel Protection saves the player for this round!
    if (allowFalafelProtection &&
        _falafelEffectThisRound == FalafelEffect.protection &&
        _falafelTargetId == target.id) {
      _latestEvents.add('🛡️ فلافل محمية أنقذت ${target.name} من الخروج!');
      _lastEliminatedPlayerId = null;
      _lastEventWasTie = false;
      _falafelTargetId = null;
      _falafelEffectThisRound = null;
      _history.add(RoundRecord(round: _round, wasTie: true));
      _advanceToNextDiscussionRound();
      return;
    }

    // 2. Boomerang bounces the first majority vote back to a voter!
    if (allowBoomerangBounce &&
        _boomerangPlayerId == target.id &&
        !_boomerangUsed &&
        livingPlayers.length >= 2) {
      _boomerangUsed = true;
      _pendingBoomerangId = target.id;
      _phase = GamePhase.boomerangTarget;
      _latestEvents.add('🔄 البوميرانج (${target.name}) ردّ التصويت!');
      return;
    }

    final eliminated = _eliminateSinglePlayer(target.id, allowLoverChain: true);
    _lastEliminatedPlayerId = eliminated.id;
    _lastEventWasTie = false;
    _lastMrWhiteGuess = null;
    _mrWhiteGuessWasCorrect = null;

    if (eliminated.role == Role.mrWhite) {
      _pendingMrWhiteId = eliminated.id;
      if (eliminated.id == _revengerPlayerId && livingPlayers.isNotEmpty) {
        _pendingRevengerAfterMrWhiteId = eliminated.id;
      }
      _phase = GamePhase.mrWhiteGuess;
      return;
    }

    if (eliminated.id == _revengerPlayerId && livingPlayers.isNotEmpty) {
      _pendingRevengerId = eliminated.id;
      _phase = GamePhase.revengerTarget;
      _latestEvents.add('⚡ المنتقمة (${eliminated.name}) تختار لاعب يخرج معاها!');
      return;
    }

    _history.add(
      RoundRecord(
        round: _round,
        wasTie: false,
        eliminatedPlayerId: eliminated.id,
        eliminatedRole: eliminated.role,
      ),
    );
    _finishVoteOrAdvanceRound();
  }

  Player _eliminateSinglePlayer(
    String playerId, {
    required bool allowLoverChain,
  }) {
    final index = _players.indexWhere((p) => p.id == playerId);
    final target = _players[index];
    final eliminated = target.copyWith(
      isEliminated: true,
      eliminatedInRound: _round,
    );
    _players[index] = eliminated;

    // Joy Fool bonus if first eliminated player of the game.
    if (_firstEliminatedPlayerId == null) {
      _firstEliminatedPlayerId = eliminated.id;
      if (eliminated.id == _joyFoolPlayerId) {
        _addBonusPoints(eliminated.id, 4);
        _latestEvents.add(
          '🎉 المهرّج الفرحان (${eliminated.name}) خرج أول واحد وربح +4 نقاط!',
        );
      }
    }

    // Falafel sabotage penalty.
    if (_falafelEffectThisRound == FalafelEffect.sabotage &&
        _falafelTargetId == eliminated.id) {
      _addBonusPoints(eliminated.id, -1);
      _latestEvents.add(
        '🌶️ الفلافل المخربة كلّفت ${eliminated.name} (-1 نقطة)!',
      );
    }

    // Duelists resolution on the first duelist eliminated.
    if (_duelistIds.length == 2 &&
        !_duelistsResolved &&
        _duelistIds.contains(eliminated.id)) {
      _duelistsResolved = true;
      final opponentId = _duelistIds.firstWhere((id) => id != eliminated.id);
      final opponent = _findPlayerOrNull(opponentId);
      _addBonusPoints(eliminated.id, -2);
      if (opponent != null) {
        _addBonusPoints(opponent.id, 2);
        _latestEvents.add(
          '⚔️ المبارزة انتهت: ${eliminated.name} (-2 نقاط) و${opponent.name} (+2 نقاط)!',
        );
      }
    }

    // Ghost haunting notice.
    if (eliminated.id == _ghostPlayerId) {
      _latestEvents.add(
        '👻 الشبح (${eliminated.name}) يكمّل يشارك ويصوّت من العالم الآخر!',
      );
    }

    // Lovers chain elimination.
    if (allowLoverChain &&
        _loverIds.length == 2 &&
        _loverIds.contains(eliminated.id)) {
      final partnerId = _loverIds.firstWhere((id) => id != eliminated.id);
      final partner = _findPlayerOrNull(partnerId);
      if (partner != null && partner.isAlive) {
        _loversRevealed = true;
        _latestEvents.add(
          '💔 العشّاق (${eliminated.name} و${partner.name}) خرجوا مع بعض!',
        );
        _eliminateSinglePlayer(partner.id, allowLoverChain: false);
      }
    }

    return eliminated;
  }

  void _addBonusPoints(String playerId, int delta) {
    _bonusPoints[playerId] = (_bonusPoints[playerId] ?? 0) + delta;
  }

  String? _swapId(String? current, String a, String b) {
    if (current == a) return b;
    if (current == b) return a;
    return current;
  }

  void _finishVoteOrAdvanceRound() {
    final evaluated = evaluateWinner();
    if (evaluated != null) {
      _winner = evaluated;
      _phase = GamePhase.finished;
      return;
    }
    _advanceToNextDiscussionRound();
  }

  void _advanceToNextDiscussionRound() {
    _round++;
    _falafelTargetId = null;
    _falafelEffectThisRound = null;
    _phase = GamePhase.discussion;
    _pickMrMemeForRound();
    _buildSpeakingOrder();
  }

  void _pickMrMemeForRound() {
    if (!_enabledSpecialRoles.contains(SpecialRole.mrMeme)) {
      _mrMemePlayerId = null;
      return;
    }
    final living = livingPlayers;
    if (living.isEmpty) {
      _mrMemePlayerId = null;
      return;
    }
    _mrMemePlayerId = living[_random.nextInt(living.length)].id;
  }

  void _buildSpeakingOrder() {
    final living = _players.where((p) => p.isAlive).toList()..shuffle(_random);
    if (_round == 1 &&
        avoidMrWhiteFirstInRound1 &&
        living.isNotEmpty &&
        living.first.role == Role.mrWhite) {
      final firstNonMrWhite = living.indexWhere((p) => p.role != Role.mrWhite);
      if (firstNonMrWhite > 0) {
        final swap = living[firstNonMrWhite];
        living[firstNonMrWhite] = living[0];
        living[0] = swap;
      }
    }
    _speakingOrder = living;
  }

  Player? _findPlayerOrNull(String id) {
    for (final player in _players) {
      if (player.id == id) return player;
    }
    return null;
  }

  void _requirePhase(GamePhase expected, String action) {
    if (_phase != expected) {
      throw StateError(
        'Cannot call $action during phase $_phase (expected $expected).',
      );
    }
  }

  void _requireValidCardIndex(int cardIndex) {
    if (cardIndex < 0 || cardIndex >= _cardToPlayerIndex.length) {
      throw RangeError.index(
        cardIndex,
        _cardToPlayerIndex,
        'cardIndex',
        'Card index must be between 0 and ${_cardToPlayerIndex.length - 1}.',
      );
    }
  }
}
