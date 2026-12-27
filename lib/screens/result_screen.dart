import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../game.dart';
import '../services/game_audio.dart';
import '../theme/app_colors.dart';
import '../theme/game_fx.dart';
import '../theme/sidi_bou_widgets.dart';
import '../theme/special_role_ui.dart';
import 'reveal_screen.dart';
import 'scoreboard_screen.dart';
import 'setup_screen.dart';

/// End-of-game result screen showing the winner, both secret words, and all roles.
class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.state});

  final AppState state;

  void _replay(BuildContext context) {
    final err = state.replayGame();
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
      return;
    }
    unawaited(GameAudio.instance.play(GameSfx.deal));
    Navigator.of(context).pushReplacement(
      gameRoute(RevealScreen(state: state)),
    );
  }

  void _goHome(BuildContext context) {
    unawaited(GameAudio.instance.play(GameSfx.tap));
    state.clearActiveGame();
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _newSetup(BuildContext context) {
    unawaited(GameAudio.instance.play(GameSfx.whoosh));
    state.clearActiveGame();
    Navigator.of(context).pushReplacement(
      gameRoute(SetupScreen(state: state)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = state.activeGame;
    if (game == null || game.winner == null) {
      return const Scaffold(body: Center(child: Text('لا توجد نتيجة متاحة')));
    }

    state.recordFinishedGameIfNeeded(game);

    final p = context.sidi;
    final winner = game.winner!;
    final (headline, subtitle, badgeBg, badgeFg, icon) = switch (winner) {
      Winner.civilians => (
          'فازوا المدنيين!',
          'لقيتوا كل الدخلاء ومستر وايت بنجاح.',
          p.oliveSoft,
          p.oliveText,
          Icons.celebration_outlined,
        ),
      Winner.outsiders => (
          'فازوا الدخلاء!',
          'بقي مدني واحد فقط في اللعبة.',
          p.terracottaSoft,
          p.terracottaText,
          Icons.theater_comedy_outlined,
        ),
      Winner.mrWhite => (
          'فاز مستر وايت!',
          'خمّن كلمة المدنيين الصحيحة "${game.lastMrWhiteGuess ?? ''}".',
          p.saffronSoft,
          p.saffronText,
          Icons.emoji_events_outlined,
        ),
    };

    return GameScaffold(
      body: Column(
        children: [
          TileDotHeader(
            title: 'نتيجة الجولة',
            subtitle: 'انتهت بعد ${game.round} جولات',
            leading: IconButton(
              tooltip: 'الرجوع للرئيسية',
              onPressed: () => _goHome(context),
              icon: const Icon(Icons.home_outlined, color: Colors.white),
            ),
            bottom: const PhaseRibbon(activeIndex: 3, compact: true),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.topCenter,
                    children: [
                      Positioned(
                        top: -12,
                        left: -18,
                        right: -18,
                        height: 230,
                        child: IgnorePointer(
                          child: _ResultConfetti(
                            isVictory: winner == Winner.civilians,
                          ),
                        ),
                      ),
                      PopIn(
                        delayMs: 40,
                        durationMs: 640,
                        fromScale: 0.84,
                        child: ArchedSecretCard(
                          borderColor: badgeFg,
                          accentColor: AppColors.saffron,
                          padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
                          child: Column(
                            children: [
                              SizedBox(
                                width: 110,
                                height: 110,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Starburst(
                                      color: badgeFg,
                                      size: 170,
                                      durationMs: 950,
                                    ),
                                    Container(
                                      width: 68,
                                      height: 68,
                                      decoration: BoxDecoration(
                                        color: badgeBg,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: badgeFg.withValues(alpha: 0.45),
                                          width: 2,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: badgeFg.withValues(alpha: 0.30),
                                            blurRadius: 18,
                                            offset: const Offset(0, 6),
                                          ),
                                        ],
                                      ),
                                      child: Icon(icon, size: 36, color: badgeFg),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                headline,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      color: badgeFg,
                                    ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                subtitle,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: p.mutedInk,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerRight,
                        end: Alignment.centerLeft,
                        colors: [
                          p.oliveSoft.withValues(alpha: 0.75),
                          p.surface,
                          p.terracottaSoft.withValues(alpha: 0.75),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: p.border, width: 1.3),
                      boxShadow: p.shadow(blur: 12, y: 5),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _WordRevealColumn(
                            label: 'كلمة المدنيين',
                            word: game.wordPair.civil,
                            arabizi: game.wordPair.civilArabizi,
                            color: p.oliveText,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 62,
                          color: p.border,
                        ),
                        Expanded(
                          child: _WordRevealColumn(
                            label: 'كلمة الدخيل',
                            word: game.wordPair.undercover,
                            arabizi: game.wordPair.undercoverArabizi,
                            color: p.terracottaText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'الأدوار الحقيقية',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: p.heading,
                        ),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < game.players.length; i++) ...[
                    FadeSlideIn(
                      key: ValueKey('result_role_${game.players[i].id}'),
                      delayMs: (i * 35).clamp(0, 210),
                      child: _PlayerRoleRow(
                        game: game,
                        player: game.players[i],
                        colorIndex:
                            state.avatarColorIndexFor(game.players[i]),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 18),
                  _ResultScoreboardCard(state: state),
                  const SizedBox(height: 20),
                  GradientActionButton(
                    onPressed: () => _replay(context),
                    icon: Icons.replay_rounded,
                    label: 'عاود جولة بنفس اللاعبين',
                    gradient: AppColors.goldGradient,
                    foregroundColor: AppColors.ink,
                    shadowColor: AppColors.saffronDeep,
                    minHeight: 58,
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => _newSetup(context),
                    icon: const Icon(Icons.tune_rounded),
                    label: const Text('تعديل إعدادات الجولة'),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => _goHome(context),
                    icon: const Icon(Icons.home_outlined),
                    label: const Text('الرجوع للرئيسية'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WordRevealColumn extends StatelessWidget {
  const _WordRevealColumn({
    required this.label,
    required this.word,
    required this.arabizi,
    required this.color,
  });

  final String label;
  final String word;
  final String? arabizi;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            word,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: context.sidi.heading,
            ),
          ),
          if (arabizi != null && arabizi!.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              arabizi!,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: context.sidi.mutedInk,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PlayerRoleRow extends StatelessWidget {
  const _PlayerRoleRow({
    required this.game,
    required this.player,
    required this.colorIndex,
  });

  final Game game;
  final Player player;
  final int colorIndex;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final (roleLabel, bg, fg) = switch (player.role) {
      Role.civil => ('مدني', p.oliveSoft, p.oliveText),
      Role.undercover => ('دخيل', p.terracottaSoft, p.terracottaText),
      Role.mrWhite => ('مستر وايت', p.saffronSoft, p.saffronText),
    };
    final specials = game.specialRolesFor(player.id);
    final points = game.bonusPointsFor(player.id);

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerRight,
          end: Alignment.centerLeft,
          colors: [p.surface, bg.withValues(alpha: 0.62)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: fg.withValues(alpha: 0.35), width: 1.2),
        boxShadow: p.shadow(blur: 10, y: 4),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
          children: [
            PlayerAvatar(
              name: player.name,
              colorIndex: colorIndex,
              eliminated: player.isEliminated,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    player.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15.5,
                    ),
                  ),
                  Text(
                    player.isEliminated
                        ? 'خرج في الجولة ${player.eliminatedInRound ?? '-'}'
                        : 'كمّل للآخر',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.mutedInk,
                    ),
                  ),
                  if (specials.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final role in specials)
                          SpecialRoleBadgeImage(
                            role: role,
                            imageSize: 20,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RoleImage(
                        role: player.role,
                        size: 20,
                        showShadow: false,
                        showBorder: false,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        roleLabel,
                        style: TextStyle(
                          color: fg,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (points != 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    points > 0 ? '+$points نقاط' : '$points نقاط',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: points > 0 ? p.oliveText : p.terracottaText,
                    ),
                  ),
                ],
              ],
            ),
          ],
      ),
    );
  }
}

class _ResultConfetti extends StatefulWidget {
  const _ResultConfetti({required this.isVictory});

  final bool isVictory;

  @override
  State<_ResultConfetti> createState() => _ResultConfettiState();
}

class _ResultConfettiState extends State<_ResultConfetti> {
  @override
  void initState() {
    super.initState();
    unawaited(
      GameAudio.instance.play(
        widget.isVictory ? GameSfx.victory : GameSfx.defeat,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1700),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => CustomPaint(
        painter: _ConfettiPainter(progress: t),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress});

  final double progress;

  static const _colors = [
    AppColors.saffron,
    AppColors.azure,
    AppColors.coral,
    AppColors.olive,
    AppColors.terracotta,
    Color(0xFFFFE38A),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final paint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < 22; i++) {
      final seedX = ((i * 53) % 100) / 100.0;
      final speed = 0.62 + ((i * 37) % 34) / 100.0;
      final drift = (((i * 29) % 61) - 30) / 30.0;
      final t = (progress * speed).clamp(0.0, 1.0);
      if (t >= 1) continue;

      final x = size.width * seedX + drift * 42 * t;
      final y = -16 + t * (size.height + 34);
      final rotation = t * (5 + i % 5) * math.pi * 0.9;
      final fade = (1.0 - t * t).clamp(0.0, 1.0);

      paint.color = _colors[i % _colors.length].withValues(alpha: fade * 0.9);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rotation);
      final w = 6.0 + (i % 3) * 2.4;
      final h = 10.0 + (i % 4) * 2.0;
      if (i.isEven) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: w, height: h),
            const Radius.circular(2),
          ),
          paint,
        );
      } else {
        canvas.drawCircle(Offset.zero, w * 0.55, paint);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _ResultScoreboardCard extends StatelessWidget {
  const _ResultScoreboardCard({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final scores = state.sortedScoreboard;
    if (scores.isEmpty) return const SizedBox.shrink();

    return Card(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: p.border, width: 1.3),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.saffronSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: AppColors.saffronDeep,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'جدول النقاط والترتيب',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 16,
                      color: p.heading,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).push(
                      gameRoute(ScoreboardScreen(state: state)),
                    );
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('عرض الكل'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < scores.length; i++) ...[
              if (i > 0) const Divider(height: 12),
              Row(
                children: [
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: i == 0
                          ? p.saffronSoft
                          : (i == 1 ? p.accentBlue.withValues(alpha: 0.18) : p.tile),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: i == 0
                              ? p.saffronText
                              : (i == 1 ? p.accentBlue : p.mutedInk),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      scores[i].name,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                        color: p.heading,
                      ),
                    ),
                  ),
                  if (scores[i].lastRoundPoints != 0) ...[
                    Text(
                      scores[i].lastRoundPoints > 0
                          ? '+${scores[i].lastRoundPoints}'
                          : '${scores[i].lastRoundPoints}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: scores[i].lastRoundPoints > 0
                            ? p.oliveText
                            : p.terracottaText,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    decoration: BoxDecoration(
                      color: i == 0 ? AppColors.saffron : p.tile,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${scores[i].totalPoints} ن',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: i == 0 ? AppColors.ink : p.heading,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
