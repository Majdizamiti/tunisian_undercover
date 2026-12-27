import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/game.dart';

void main() {
  const samplePair = WordPair(
    civil: 'كسكسي',
    undercover: 'مقرونة',
    civilArabizi: 'couscous',
    undercoverArabizi: 'makrouna',
  );

  List<String> names(int count) => [for (var i = 1; i <= count; i++) 'P$i'];

  Player findByRole(Game game, Role role, {bool aliveOnly = true}) {
    return game.players.firstWhere(
      (p) => p.role == role && (!aliveOnly || p.isAlive),
    );
  }

  void completeReveal(Game game) {
    while (game.phase == GamePhase.reveal) {
      game.advanceReveal();
    }
  }

  group('Game.start validation', () {
    test('rejects fewer than 3 or more than 12 players', () {
      expect(
        () => Game.start(playerNames: names(2), wordPair: samplePair),
        throwsArgumentError,
      );
      expect(
        () => Game.start(playerNames: names(13), wordPair: samplePair),
        throwsArgumentError,
      );
    });

    test('rejects blank player names', () {
      expect(
        () => Game.start(
          playerNames: ['Amine', '   ', 'Salma'],
          wordPair: samplePair,
        ),
        throwsArgumentError,
      );
    });

    test('allows duplicate display names with unique IDs', () {
      final game = Game.start(
        playerNames: ['Youssef', 'Youssef', 'Ines'],
        wordPair: samplePair,
        random: Random(1),
      );
      final ids = game.players.map((p) => p.id).toSet();
      expect(ids.length, 3);
    });

    test('rejects negative counts, zero outsiders, or fewer than 2 civilians', () {
      expect(
        () => Game.start(
          playerNames: names(4),
          wordPair: samplePair,
          undercoverCount: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => Game.start(
          playerNames: names(4),
          wordPair: samplePair,
          mrWhiteCount: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => Game.start(
          playerNames: names(4),
          wordPair: samplePair,
          undercoverCount: 0,
          mrWhiteCount: 0,
        ),
        throwsArgumentError,
      );
      expect(
        () => Game.start(
          playerNames: names(3),
          wordPair: samplePair,
          undercoverCount: 1,
          mrWhiteCount: 1,
        ),
        throwsArgumentError,
      );
    });

    test('rejects blank or equivalent word pairs', () {
      expect(
        () => Game.start(
          playerNames: names(4),
          wordPair: const WordPair(civil: '  ', undercover: 'قهوة'),
        ),
        throwsArgumentError,
      );
      expect(
        () => Game.start(
          playerNames: names(4),
          wordPair: const WordPair(civil: 'قهوة', undercover: 'قهوه'),
        ),
        throwsArgumentError,
      );
    });

    test('maxOutsidersFor leaves at least 2 civilians', () {
      expect(Game.maxOutsidersFor(2), 0);
      expect(Game.maxOutsidersFor(3), 1);
      expect(Game.maxOutsidersFor(4), 2);
      expect(Game.maxOutsidersFor(12), 10);
    });
  });

  group('Role assignment and reveal phase', () {
    test('assigns exact role counts and matching words', () {
      final game = Game.start(
        playerNames: names(6),
        wordPair: samplePair,
        undercoverCount: 1,
        mrWhiteCount: 1,
        random: Random(42),
      );

      expect(game.phase, GamePhase.reveal);
      expect(game.round, 1);
      expect(game.livingCiviliansCount, 4);
      expect(game.livingUndercoverCount, 1);
      expect(game.livingMrWhiteCount, 1);

      for (final player in game.players) {
        switch (player.role) {
          case Role.civil:
            expect(player.word, 'كسكسي');
            expect(player.arabizi, 'couscous');
          case Role.undercover:
            expect(player.word, 'مقرونة');
            expect(player.arabizi, 'makrouna');
          case Role.mrWhite:
            expect(player.word, isNull);
            expect(player.arabizi, isNull);
        }
      }
    });

    test('supports full reveal progression into discussion', () {
      final game = Game.start(
        playerNames: names(3),
        wordPair: samplePair,
        random: Random(7),
      );

      for (var i = 0; i < 3; i++) {
        expect(game.phase, GamePhase.reveal);
        expect(game.currentRevealIndex, i);
        expect(game.currentRevealPlayer, same(game.players[i]));
        game.advanceReveal();
      }

      expect(game.phase, GamePhase.discussion);
      expect(game.currentRevealPlayer, isNull);
      expect(game.speakingOrder.length, 3);
    });

    test('card picking lets each player choose one unique card and keeps role counts exact', () {
      final game = Game.start(
        playerNames: names(6),
        wordPair: samplePair,
        undercoverCount: 1,
        mrWhiteCount: 1,
        random: Random(99),
      );

      expect(game.cardCount, 6);
      expect(game.cardOwners.every((o) => o == null), isTrue);

      final pickOrder = [5, 2, 0, 4, 1, 3];
      for (var i = 0; i < pickOrder.length; i++) {
        final cardIdx = pickOrder[i];
        final expectedPlayerId = game.players[i].id;

        expect(game.hasCurrentPlayerClaimedCard, isFalse);
        expect(game.isCardClaimed(cardIdx), isFalse);

        final claimed = game.claimRevealCard(cardIdx);
        expect(claimed.id, expectedPlayerId);
        expect(game.hasCurrentPlayerClaimedCard, isTrue);
        expect(game.currentPlayerClaimedCardIndex, cardIdx);
        expect(game.isCardClaimed(cardIdx), isTrue);
        expect(game.cardOwner(cardIdx)?.id, expectedPlayerId);

        // Cannot claim a second card during the same player's turn.
        final remaining = pickOrder.where((c) => !game.isCardClaimed(c)).toList();
        if (remaining.isNotEmpty) {
          expect(() => game.claimRevealCard(remaining.first), throwsStateError);
        }

        // Cannot re-claim an already claimed card.
        expect(() => game.claimRevealCard(cardIdx), throwsStateError);

        game.advanceReveal();
      }

      expect(game.phase, GamePhase.discussion);
      expect(game.livingCiviliansCount, 4);
      expect(game.livingUndercoverCount, 1);
      expect(game.livingMrWhiteCount, 1);
      expect(game.cardOwners.every((o) => o != null), isTrue);
      expect(game.cardOwners.map((o) => o!.id).toSet().length, 6);
      expect(() => game.claimRevealCard(0), throwsStateError);
    });

    test('claimRevealCard rejects out-of-range card index and resets on replay', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: samplePair,
        random: Random(12),
      );

      expect(() => game.claimRevealCard(-1), throwsRangeError);
      expect(() => game.claimRevealCard(4), throwsRangeError);

      game.claimRevealCard(2);
      expect(game.isCardClaimed(2), isTrue);

      final replayed = game.replay(newWordPair: samplePair, random: Random(13));
      expect(replayed.cardCount, 4);
      expect(replayed.cardOwners.every((o) => o == null), isTrue);
      expect(replayed.hasCurrentPlayerClaimedCard, isFalse);
    });

    test('avoids Mr. White as first speaker in round 1 when enabled', () {
      for (var seed = 0; seed < 50; seed++) {
        final game = Game.start(
          playerNames: names(3),
          wordPair: samplePair,
          undercoverCount: 0,
          mrWhiteCount: 1,
          avoidMrWhiteFirstInRound1: true,
          random: Random(seed),
        );
        completeReveal(game);
        expect(game.speakingOrder.first.role, isNot(Role.mrWhite));
      }
    });

    test('replay starts a new game with same players and role counts', () {
      final first = Game.start(
        playerNames: ['Amina', 'Bilel', 'Chaima', 'Dali'],
        wordPair: samplePair,
        undercoverCount: 1,
        mrWhiteCount: 1,
        random: Random(10),
      );
      const nextPair = WordPair(civil: 'تاي', undercover: 'قهوة');
      final second = first.replay(newWordPair: nextPair, random: Random(11));

      expect(second.phase, GamePhase.reveal);
      expect(second.round, 1);
      expect(second.players.map((p) => p.name), ['Amina', 'Bilel', 'Chaima', 'Dali']);
      expect(second.livingUndercoverCount, 1);
      expect(second.livingMrWhiteCount, 1);
      expect(second.wordPair.civil, 'تاي');
    });
  });

  group('Voting, ties, and win conditions', () {
    test('tie vote eliminates nobody and advances round', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: samplePair,
        random: Random(5),
      );
      completeReveal(game);
      game.startVoting();
      game.declareTie();

      expect(game.phase, GamePhase.discussion);
      expect(game.round, 2);
      expect(game.livingPlayers.length, 4);
      expect(game.lastEventWasTie, isTrue);
      expect(game.lastEliminatedPlayer, isNull);
      expect(game.history.length, 1);
      expect(game.history.single.wasTie, isTrue);
    });

    test('civilians win when all outsiders are eliminated', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: samplePair,
        undercoverCount: 1,
        mrWhiteCount: 0,
        random: Random(3),
      );
      completeReveal(game);
      game.startVoting();

      final undercover = findByRole(game, Role.undercover);
      game.eliminatePlayer(undercover.id);

      expect(game.phase, GamePhase.finished);
      expect(game.winner, Winner.civilians);
      expect(game.lastEliminatedPlayer?.id, undercover.id);
      expect(game.lastEliminatedPlayer?.eliminatedInRound, 1);
    });

    test('outsiders win when only one civilian remains', () {
      final game = Game.start(
        playerNames: names(3),
        wordPair: samplePair,
        undercoverCount: 1,
        mrWhiteCount: 0,
        random: Random(9),
      );
      completeReveal(game);
      game.startVoting();

      final civil = findByRole(game, Role.civil);
      game.eliminatePlayer(civil.id);

      expect(game.phase, GamePhase.finished);
      expect(game.winner, Winner.outsiders);
      expect(game.livingCiviliansCount, 1);
    });

    test('game continues with 2 civilians and 1 outsider', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: samplePair,
        undercoverCount: 1,
        mrWhiteCount: 0,
        random: Random(2),
      );
      completeReveal(game);
      game.startVoting();

      final civil = findByRole(game, Role.civil);
      game.eliminatePlayer(civil.id);

      expect(game.phase, GamePhase.discussion);
      expect(game.round, 2);
      expect(game.winner, isNull);
      expect(game.livingCiviliansCount, 2);
      expect(game.livingOutsidersCount, 1);
      expect(game.speakingOrder.length, 3);
    });

    test('rejects unknown or already eliminated player IDs', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: samplePair,
        random: Random(8),
      );
      completeReveal(game);
      game.startVoting();

      expect(() => game.eliminatePlayer('does-not-exist'), throwsArgumentError);

      final civil = findByRole(game, Role.civil);
      game.eliminatePlayer(civil.id);
      game.startVoting();

      expect(() => game.eliminatePlayer(civil.id), throwsStateError);
    });

    test('throws StateError when methods are called in wrong phase', () {
      final game = Game.start(
        playerNames: names(3),
        wordPair: samplePair,
        random: Random(1),
      );

      expect(() => game.startVoting(), throwsStateError);
      expect(() => game.declareTie(), throwsStateError);
      expect(() => game.submitMrWhiteGuess('كسكسي'), throwsStateError);
      expect(() => game.skipMrWhiteGuess(), throwsStateError);
      expect(() => game.recordWordPeek(game.players.first.id), throwsStateError);

      completeReveal(game);
      expect(() => game.advanceReveal(), throwsStateError);
      expect(() => game.declareTie(), throwsStateError);
    });

    test('recordWordPeek tracks declared forgetful players and rejects eliminated players', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: samplePair,
        random: Random(21),
      );
      completeReveal(game);

      final p0 = game.players[0];
      final p1 = game.players[1];

      expect(game.lastWordPeekPlayer, isNull);
      expect(game.hasPlayerPeekedWord(p0.id), isFalse);
      expect(game.wordPeekCountFor(p0.id), 0);

      final peeked = game.recordWordPeek(p0.id);
      expect(peeked.id, p0.id);
      expect(game.lastWordPeekPlayer?.id, p0.id);
      expect(game.hasPlayerPeekedWord(p0.id), isTrue);
      expect(game.wordPeekCountFor(p0.id), 1);
      expect(game.wordPeekCountFor(p1.id), 0);

      // Works during vote phase as well and increments count.
      game.startVoting();
      game.recordWordPeek(p0.id);
      expect(game.wordPeekCountFor(p0.id), 2);

      // Unknown or eliminated player is rejected.
      expect(() => game.recordWordPeek('missing'), throwsArgumentError);

      final civil = findByRole(game, Role.civil);
      game.eliminatePlayer(civil.id);
      if (game.phase == GamePhase.discussion || game.phase == GamePhase.vote) {
        expect(() => game.recordWordPeek(civil.id), throwsStateError);
      }
    });
  });

  group('Mr. White elimination and guess', () {
    test('correct guess wins immediately even when last outsider', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: samplePair,
        undercoverCount: 0,
        mrWhiteCount: 1,
        random: Random(12),
      );
      completeReveal(game);
      game.startVoting();

      final mrWhite = findByRole(game, Role.mrWhite);
      game.eliminatePlayer(mrWhite.id);

      expect(game.phase, GamePhase.mrWhiteGuess);
      expect(game.pendingMrWhitePlayer?.id, mrWhite.id);

      final correct = game.submitMrWhiteGuess('الكسكسي');
      expect(correct, isTrue);
      expect(game.phase, GamePhase.finished);
      expect(game.winner, Winner.mrWhite);
      expect(game.mrWhiteGuessWasCorrect, isTrue);
      expect(game.history.single.mrWhiteGuessCorrect, isTrue);
    });

    test('incorrect guess ends game for civilians when no outsiders remain', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: samplePair,
        undercoverCount: 0,
        mrWhiteCount: 1,
        random: Random(13),
      );
      completeReveal(game);
      game.startVoting();

      final mrWhite = findByRole(game, Role.mrWhite);
      game.eliminatePlayer(mrWhite.id);

      final correct = game.submitMrWhiteGuess('مقرونة');
      expect(correct, isFalse);
      expect(game.phase, GamePhase.finished);
      expect(game.winner, Winner.civilians);
      expect(game.pendingMrWhitePlayer, isNull);
    });

    test('incorrect guess resumes discussion when another outsider remains', () {
      final game = Game.start(
        playerNames: names(5),
        wordPair: samplePair,
        undercoverCount: 1,
        mrWhiteCount: 1,
        random: Random(14),
      );
      completeReveal(game);
      game.startVoting();

      final mrWhite = findByRole(game, Role.mrWhite);
      game.eliminatePlayer(mrWhite.id);
      expect(game.phase, GamePhase.mrWhiteGuess);

      final correct = game.submitMrWhiteGuess('حاجة أخرى');
      expect(correct, isFalse);
      expect(game.phase, GamePhase.discussion);
      expect(game.round, 2);
      expect(game.livingOutsidersCount, 1);
      expect(game.livingCiviliansCount, 3);
    });

    test('skipMrWhiteGuess counts as incorrect guess', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: samplePair,
        undercoverCount: 0,
        mrWhiteCount: 1,
        random: Random(15),
      );
      completeReveal(game);
      game.startVoting();

      final mrWhite = findByRole(game, Role.mrWhite);
      game.eliminatePlayer(mrWhite.id);
      game.skipMrWhiteGuess();

      expect(game.phase, GamePhase.finished);
      expect(game.winner, Winner.civilians);
      expect(game.lastMrWhiteGuess, isNull);
      expect(game.mrWhiteGuessWasCorrect, isFalse);
    });
  });

  group('Arabic normalization and guess tolerance', () {
    test('normalizes Alef, Ta Marbuta, Ya, diacritics, tatweel, and punctuation', () {
      expect(normalizeArabicWord('أَحْمَدُ'), normalizeArabicWord('احمد'));
      expect(normalizeArabicWord('إبراهيم'), normalizeArabicWord('ابراهيم'));
      expect(normalizeArabicWord('آمنة'), normalizeArabicWord('امنه'));
      expect(normalizeArabicWord('مقرونة'), normalizeArabicWord('مقرونه'));
      expect(normalizeArabicWord('مقهى'), normalizeArabicWord('مقهي'));
      expect(normalizeArabicWord('قـــهوة!'), normalizeArabicWord('قهوه'));
      expect(normalizeArabicWord('طائرة'), normalizeArabicWord('طايره'));
      expect(normalizeArabicWord('مؤمن'), normalizeArabicWord('مومن'));
    });

    test('matches Arabic spelling variants and leading definite article', () {
      const coffeePair = WordPair(
        civil: 'قهوة',
        undercover: 'تاي',
        civilArabizi: '9ahwa',
      );

      expect(isMrWhiteGuessCorrect('قهوة', coffeePair), isTrue);
      expect(isMrWhiteGuessCorrect('قهوه', coffeePair), isTrue);
      expect(isMrWhiteGuessCorrect('القهوة', coffeePair), isTrue);
      expect(isMrWhiteGuessCorrect('قَهْوَةٌ', coffeePair), isTrue);
      expect(isMrWhiteGuessCorrect('قـــهوه', coffeePair), isTrue);
      expect(isMrWhiteGuessCorrect('  9AHWA! ', coffeePair), isTrue);
      expect(isMrWhiteGuessCorrect('تاي', coffeePair), isFalse);
      expect(isMrWhiteGuessCorrect('   ', coffeePair), isFalse);
    });

    test('does not match overly short words stripped to empty', () {
      const pair = WordPair(civil: 'ال', undercover: 'لا');
      expect(isMrWhiteGuessCorrect('ال', pair), isTrue);
      expect(isMrWhiteGuessCorrect('لا', pair), isFalse);
    });
  });
}
