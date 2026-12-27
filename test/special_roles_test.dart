import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:game/game.dart';

void main() {
  const pair = WordPair(civil: 'كسكسي', undercover: 'مقرونة');
  List<String> names(int count) => [for (var i = 1; i <= count; i++) 'P$i'];

  void completeReveal(Game game) {
    while (game.phase == GamePhase.reveal) {
      game.advanceReveal();
    }
  }

  group('Special role minimum player validation', () {
    test('enforces minPlayers for Lovers, Revenger, Duelists (5+) and Falafel Vendor (4+)', () {
      for (final role in [
        SpecialRole.lovers,
        SpecialRole.revenger,
        SpecialRole.duelists,
      ]) {
        expect(
          () => Game.start(
            playerNames: names(4),
            wordPair: pair,
            enabledSpecialRoles: {role},
          ),
          throwsArgumentError,
        );
      }
      expect(
        () => Game.start(
          playerNames: names(3),
          wordPair: pair,
          enabledSpecialRoles: {SpecialRole.falafelVendor},
        ),
        throwsArgumentError,
      );
    });
  });

  group('Individual special roles', () {
    test('Goddess of Justice resolves ties even after being eliminated', () {
      final game = Game.start(
        playerNames: names(5),
        wordPair: pair,
        undercoverCount: 1,
        enabledSpecialRoles: {SpecialRole.goddessOfJustice},
        random: Random(1),
      );
      completeReveal(game);

      final goddess = game.goddessPlayer!;
      expect(goddess.isAlive, isTrue);

      game.startVoting();
      game.eliminatePlayer(goddess.id);

      // Even if eliminated, Goddess can still break ties.
      if (game.phase == GamePhase.discussion) {
        game.startVoting();
        final target = game.livingPlayers.first;
        game.goddessResolveTie(target.id);
        expect(target.id, isIn(game.eliminatedPlayers.map((p) => p.id)));
        expect(game.latestEvents.any((e) => e.contains('آلهة العدل')), isTrue);
      }
    });

    test('Lovers are eliminated together and identity is revealed only then', () {
      final game = Game.start(
        playerNames: names(5),
        wordPair: pair,
        undercoverCount: 1,
        enabledSpecialRoles: {SpecialRole.lovers},
        random: Random(2),
      );
      completeReveal(game);

      expect(game.lovers.length, 2);
      expect(game.loversRevealed, isFalse);

      final firstLover = game.lovers.first;
      final secondLover = game.lovers.last;
      expect(game.loverPartnerOf(firstLover.id)?.id, secondLover.id);

      game.startVoting();
      game.eliminatePlayer(firstLover.id);

      expect(game.loversRevealed, isTrue);
      expect(game.players.firstWhere((p) => p.id == firstLover.id).isEliminated, isTrue);
      expect(game.players.firstWhere((p) => p.id == secondLover.id).isEliminated, isTrue);
      expect(game.latestEvents.any((e) => e.contains('العشّاق')), isTrue);
    });

    test('Mr. Meme chooses a living player each round', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: pair,
        enabledSpecialRoles: {SpecialRole.mrMeme},
        random: Random(3),
      );
      completeReveal(game);

      expect(game.mrMemePlayer, isNotNull);
      expect(game.mrMemePlayer!.isAlive, isTrue);

      game.startVoting();
      game.declareTie();
      expect(game.round, 2);
      expect(game.mrMemePlayer, isNotNull);
      expect(game.mrMemePlayer!.isAlive, isTrue);
    });

    test('Revenger eliminates another living player on elimination', () {
      final game = Game.start(
        playerNames: names(5),
        wordPair: pair,
        undercoverCount: 1,
        enabledSpecialRoles: {SpecialRole.revenger},
        random: Random(4),
      );
      completeReveal(game);

      final revenger = game.players.firstWhere(
        (p) => game.playerHasSpecialRole(p.id, SpecialRole.revenger),
      );

      game.startVoting();
      game.eliminatePlayer(revenger.id);

      expect(game.phase, GamePhase.revengerTarget);
      expect(game.pendingRevengerPlayer?.id, revenger.id);

      final victim = game.livingPlayers.first;
      game.resolveRevengerTarget(victim.id);

      expect(game.players.firstWhere((p) => p.id == victim.id).isEliminated, isTrue);
      expect(game.latestEvents.any((e) => e.contains('المنتقمة')), isTrue);
    });

    test('Duelists award -2 to first eliminated and +2 to survivor', () {
      final game = Game.start(
        playerNames: names(5),
        wordPair: pair,
        undercoverCount: 1,
        enabledSpecialRoles: {SpecialRole.duelists},
        random: Random(5),
      );
      completeReveal(game);

      expect(game.duelists.length, 2);
      expect(game.duelistsResolved, isFalse);

      final d1 = game.duelists.first;
      final d2 = game.duelists.last;

      game.startVoting();
      game.eliminatePlayer(d1.id);

      expect(game.duelistsResolved, isTrue);
      expect(game.bonusPointsFor(d1.id), -2);
      expect(game.bonusPointsFor(d2.id), 2);
      expect(game.latestEvents.any((e) => e.contains('المبارزة')), isTrue);
    });

    test('Ghost continues haunting after elimination without counting as living', () {
      final game = Game.start(
        playerNames: names(4),
        wordPair: pair,
        undercoverCount: 1,
        enabledSpecialRoles: {SpecialRole.ghost},
        random: Random(6),
      );
      completeReveal(game);

      final ghost = game.players.firstWhere(
        (p) => game.playerHasSpecialRole(p.id, SpecialRole.ghost),
      );
      expect(game.activeGhosts, isEmpty);

      game.startVoting();
      game.eliminatePlayer(ghost.id);

      expect(game.activeGhosts.map((g) => g.id), [ghost.id]);
      expect(game.livingPlayers.any((p) => p.id == ghost.id), isFalse);
      expect(game.latestEvents.any((e) => e.contains('الشبح')), isTrue);
    });

    test('Falafel Vendor delivers protection or sabotage to another living player', () {
      var sawProtection = false;
      var sawSabotage = false;

      for (var seed = 0; seed < 40 && (!sawProtection || !sawSabotage); seed++) {
        final game = Game.start(
          playerNames: names(4),
          wordPair: pair,
          undercoverCount: 1,
          enabledSpecialRoles: {SpecialRole.falafelVendor},
          random: Random(seed),
        );
        completeReveal(game);

        final vendor = game.falafelVendorPlayer!;
        expect(game.isFalafelPendingThisRound, isTrue);
        expect(() => game.giveFalafel(vendor.id), throwsStateError);

        final recipient = game.livingPlayers.firstWhere((p) => p.id != vendor.id);
        final effect = game.giveFalafel(recipient.id);
        expect(game.isFalafelPendingThisRound, isFalse);

        game.startVoting();
        game.eliminatePlayer(recipient.id);

        if (effect == FalafelEffect.protection) {
          sawProtection = true;
          expect(game.players.firstWhere((p) => p.id == recipient.id).isAlive, isTrue);
          expect(game.latestEvents.any((e) => e.contains('فلافل محمية')), isTrue);
        } else {
          sawSabotage = true;
          expect(game.players.firstWhere((p) => p.id == recipient.id).isEliminated, isTrue);
          expect(game.bonusPointsFor(recipient.id), -1);
        }
      }

      expect(sawProtection, isTrue);
      expect(sawSabotage, isTrue);
    });

    test('Boomerang bounces first majority vote once and is spent afterward', () {
      final game = Game.start(
        playerNames: names(5),
        wordPair: pair,
        undercoverCount: 1,
        enabledSpecialRoles: {SpecialRole.boomerang},
        random: Random(7),
      );
      completeReveal(game);

      final boomerang = game.players.firstWhere(
        (p) => game.playerHasSpecialRole(p.id, SpecialRole.boomerang),
      );
      expect(game.boomerangUsed, isFalse);

      game.startVoting();
      game.eliminatePlayer(boomerang.id);

      expect(game.phase, GamePhase.boomerangTarget);
      expect(game.boomerangUsed, isTrue);

      final voter = game.livingPlayers.firstWhere((p) => p.id != boomerang.id);
      game.resolveBoomerangTarget(voter.id);

      expect(game.players.firstWhere((p) => p.id == boomerang.id).isAlive, isTrue);
      expect(game.players.firstWhere((p) => p.id == voter.id).isEliminated, isTrue);

      // Second time voted out, Boomerang power is spent.
      if (game.phase == GamePhase.discussion) {
        game.startVoting();
        game.eliminatePlayer(boomerang.id);
        expect(game.phase, isNot(GamePhase.boomerangTarget));
        expect(game.players.firstWhere((p) => p.id == boomerang.id).isEliminated, isTrue);
      }
    });

    test('Joy Fool scores +4 only when voted out first', () {
      final game = Game.start(
        playerNames: names(5),
        wordPair: pair,
        undercoverCount: 1,
        enabledSpecialRoles: {SpecialRole.joyFool},
        random: Random(8),
      );
      completeReveal(game);

      final joyFool = game.players.firstWhere(
        (p) => game.playerHasSpecialRole(p.id, SpecialRole.joyFool),
      );

      game.startVoting();
      game.eliminatePlayer(joyFool.id);
      expect(game.bonusPointsFor(joyFool.id), 4);
      expect(game.latestEvents.any((e) => e.contains('+4')), isTrue);
    });

    test('special roles travel with the mystery card when claiming cards', () {
      final game = Game.start(
        playerNames: names(6),
        wordPair: pair,
        undercoverCount: 1,
        enabledSpecialRoles: {
          SpecialRole.goddessOfJustice,
          SpecialRole.lovers,
          SpecialRole.revenger,
          SpecialRole.duelists,
          SpecialRole.ghost,
          SpecialRole.falafelVendor,
          SpecialRole.boomerang,
          SpecialRole.joyFool,
        },
        random: Random(42),
      );

      for (final cardIdx in [5, 3, 1, 4, 0, 2]) {
        game.claimRevealCard(cardIdx);
        game.advanceReveal();
      }

      expect(game.goddessPlayer, isNotNull);
      expect(game.lovers.length, 2);
      expect(game.duelists.length, 2);
      expect(game.falafelVendorPlayer, isNotNull);
      expect(
        game.players.any((p) => game.playerHasSpecialRole(p.id, SpecialRole.revenger)),
        isTrue,
      );
      expect(
        game.players.any((p) => game.playerHasSpecialRole(p.id, SpecialRole.ghost)),
        isTrue,
      );
      expect(
        game.players.any((p) => game.playerHasSpecialRole(p.id, SpecialRole.boomerang)),
        isTrue,
      );
      expect(
        game.players.any((p) => game.playerHasSpecialRole(p.id, SpecialRole.joyFool)),
        isTrue,
      );
    });
  });
}
