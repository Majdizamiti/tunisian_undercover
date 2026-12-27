import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../game.dart';
import '../services/game_audio.dart';
import '../theme/app_colors.dart';
import '../theme/game_fx.dart';
import '../theme/sidi_bou_widgets.dart';
import '../theme/special_role_ui.dart';
import 'discussion_screen.dart';
import 'forgot_word_screen.dart';
import 'mr_white_guess_screen.dart';
import 'result_screen.dart';
import 'special_target_screen.dart';

/// Voting screen where players select one living player to eliminate or declare a tie.
class VoteScreen extends StatefulWidget {
  const VoteScreen({super.key, required this.state});

  final AppState state;

  @override
  State<VoteScreen> createState() => _VoteScreenState();
}

class _VoteScreenState extends State<VoteScreen> {
  String? _selectedPlayerId;

  AppState get state => widget.state;

  Future<void> _confirmElimination(Player target) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الإقصاء'),
        content: Text(
          'متأكدين تحبّوا تخرّجوا ${target.name} من الجولة؟',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.terracotta,
            ),
            child: const Text('أكيد، خرّجوه'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    unawaited(GameAudio.instance.play(GameSfx.vote));
    state.eliminatePlayer(target.id);
    final afterGame = state.activeGame;
    if (afterGame != null &&
        (afterGame.phase == GamePhase.revengerTarget ||
            afterGame.phase == GamePhase.boomerangTarget)) {
      _routeAfterVote();
      return;
    }
    if (afterGame != null && afterGame.lastEventWasTie == false && afterGame.lastEliminatedPlayer == null) {
      // Saved by Falafel Protection!
      _routeAfterVote();
      return;
    }
    await _showEliminationRevealDialog(context, target);
    if (!mounted) return;
    _routeAfterVote();
  }

  Future<void> _showEliminationRevealDialog(BuildContext context, Player player) async {
    final (roleTitle, roleDesc, bg, fg) = switch (player.role) {
      Role.civil => (
          '${player.name} طلع مدني!',
          'للأسف، خرج مدني بريء من اللعبة!',
          AppColors.oliveSoft,
          AppColors.olive,
        ),
      Role.undercover => (
          '${player.name} طلع دخيل!',
          'مبروك! صفقتوا لدخيل وزعتوا عليه الشكوك.',
          AppColors.terracottaSoft,
          AppColors.terracotta,
        ),
      Role.mrWhite => (
          '${player.name} طلع مستر وايت!',
          'لقيتوا مستر وايت! عنده فرصة أخيرة باش يخمن كلمة المدنيين!',
          AppColors.saffronSoft,
          AppColors.saffronDark,
        ),
    };

    unawaited(
      GameAudio.instance.play(
        switch (player.role) {
          Role.civil => GameSfx.eliminate,
          Role.undercover => GameSfx.sparkle,
          Role.mrWhite => GameSfx.sting,
        },
      ),
    );

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            PopIn(
              durationMs: 520,
              fromScale: 0.5,
              child: RoleImage(role: player.role, size: 48),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                roleTitle,
                style: TextStyle(fontWeight: FontWeight.w900, color: fg, fontSize: 18),
              ),
            ),
          ],
        ),
        content: Text(
          roleDesc,
          style: const TextStyle(fontSize: 15.5, height: 1.45),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: FilledButton.styleFrom(backgroundColor: fg),
            child: const Text('متابعة'),
          ),
        ],
      ),
    );
  }

  void _declareTie() {
    unawaited(GameAudio.instance.play(GameSfx.whoosh));
    state.declareTie();
    _routeAfterVote();
  }

  Future<void> _goddessBreakTie(Game game) async {
    final goddess = game.goddessPlayer;
    if (goddess == null) {
      _declareTie();
      return;
    }

    final chosen = await showModalBottomSheet<Player>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final p = sheetContext.sidi;
        return Container(
          decoration: BoxDecoration(
            color: p.wall,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: p.border,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'آلهة العدل (${goddess.name}) تكسر التعادل',
                  textAlign: TextAlign.center,
                  style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: p.heading,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  'اختار اللاعب اللي تحب تخرّجو:',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.mutedInk, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: game.livingPlayers.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final target = game.livingPlayers[index];
                      return Card(
                        child: ListTile(
                          leading: PlayerAvatar(
                            name: target.name,
                            colorIndex: state.avatarColorIndexFor(target),
                          ),
                          title: Text(
                            target.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          trailing: SpecialRoleImage(
                            role: SpecialRole.goddessOfJustice,
                            size: 32,
                          ),
                          onTap: () => Navigator.of(sheetContext).pop(target),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen == null || !mounted) return;
    state.goddessResolveTie(chosen.id);
    if (game.phase != GamePhase.revengerTarget &&
        game.phase != GamePhase.boomerangTarget &&
        game.lastEliminatedPlayer != null) {
      await _showEliminationRevealDialog(context, chosen);
    } else {
      unawaited(GameAudio.instance.play(GameSfx.sting));
    }
    if (!mounted) return;
    _routeAfterVote();
  }

  Future<void> _handleHomeButton() async {
    final quit = await confirmQuitGame(context);
    if (quit && mounted) {
      state.clearActiveGame();
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  void _routeAfterVote() {
    final game = state.activeGame;
    if (game == null || !mounted) return;

    final Widget next = switch (game.phase) {
      GamePhase.mrWhiteGuess => MrWhiteGuessScreen(state: state),
      GamePhase.revengerTarget => SpecialTargetScreen(state: state),
      GamePhase.boomerangTarget => SpecialTargetScreen(state: state),
      GamePhase.finished => ResultScreen(state: state),
      GamePhase.discussion => DiscussionScreen(state: state),
      _ => DiscussionScreen(state: state),
    };

    Navigator.of(context).pushReplacement(gameRoute(next));
  }

  @override
  Widget build(BuildContext context) {
    final game = state.activeGame;
    if (game == null) {
      return const Scaffold(body: Center(child: Text('لا توجد جولة نشطة')));
    }

    final living = game.livingPlayers;
    Player? selected;
    for (final p in living) {
      if (p.id == _selectedPlayerId) {
        selected = p;
        break;
      }
    }

    return GameScaffold(
      body: Column(
        children: [
          TileDotHeader(
            title: 'التصويت',
            subtitle: 'الجولة ${game.round} · اختاروا شكون يخرج',
            leading: IconButton(
              tooltip: 'الرجوع للرئيسية',
              onPressed: _handleHomeButton,
              icon: const Icon(Icons.home_outlined, color: Colors.white),
            ),
            bottom: const PhaseRibbon(activeIndex: 2, compact: true),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'صوتو على اللاعب اللي تشكّوا فيه، وبعد أكّدوا الإقصاء.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: context.sidi.mutedInk,
                      fontWeight: FontWeight.w600,
                      fontSize: 14.5,
                    ),
                  ),
                  if (game.activeGhosts.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Card(
                      color: SpecialRole.ghost.color.withValues(alpha: 0.12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                        side: BorderSide(color: SpecialRole.ghost.color),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            SpecialRoleImage(
                              role: SpecialRole.ghost,
                              size: 40,
                              animated: true,
                              glow: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'الشبح (${game.activeGhosts.map((g) => g.name).join("، ")}) ينجم يصوّت مع الباقين!',
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  for (var i = 0; i < living.length; i++) ...[
                    FadeSlideIn(
                      key: ValueKey('vote_row_${living[i].id}'),
                      delayMs: (i * 30).clamp(0, 180),
                      child: _VotePlayerCard(
                        player: living[i],
                        colorIndex: state.avatarColorIndexFor(living[i]),
                        peekCount: game.wordPeekCountFor(living[i].id),
                        falafelEffect:
                            game.falafelTargetPlayer?.id == living[i].id
                                ? game.falafelEffectThisRound
                                : null,
                        selected: living[i].id == _selectedPlayerId,
                        onTap: () {
                          triggerRoleNeutralFeedback();
                          setState(() => _selectedPlayerId = living[i].id);
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await ForgotWordFlow.show(context, state);
                      if (mounted) setState(() {});
                    },
                    icon: const Icon(Icons.visibility_outlined),
                    label: const Text('نسيت كلمتي؟ (إعلان وفتح بطاقتي)'),
                  ),
                  const SizedBox(height: 12),
                  GradientActionButton(
                    onPressed: selected != null
                        ? () => _confirmElimination(selected!)
                        : null,
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [AppColors.coral, AppColors.terracotta],
                    ),
                    foregroundColor: Colors.white,
                    shadowColor: AppColors.terracotta,
                    icon: Icons.person_remove_outlined,
                    minHeight: 58,
                    label: selected == null
                        ? 'اختار لاعب للتصويت'
                        : 'تأكيد إقصاء ${selected.name}',
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: game.goddessPlayer != null
                        ? () => _goddessBreakTie(game)
                        : _declareTie,
                    icon: game.goddessPlayer != null
                        ? SpecialRoleImage(
                            role: SpecialRole.goddessOfJustice,
                            size: 24,
                            showBorder: false,
                            showShadow: false,
                          )
                        : const Icon(Icons.balance_outlined),
                    label: Text(
                      game.goddessPlayer != null
                          ? 'تعادل — آلهة العدل (${game.goddessPlayer!.name}) تقرر'
                          : 'تعادل (ما يخرج حتى حد)',
                    ),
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

class _VotePlayerCard extends StatelessWidget {
  const _VotePlayerCard({
    required this.player,
    required this.colorIndex,
    required this.peekCount,
    this.falafelEffect,
    required this.selected,
    required this.onTap,
  });

  final Player player;
  final int colorIndex;
  final int peekCount;
  final FalafelEffect? falafelEffect;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    return Semantics(
      button: true,
      selected: selected,
      child: BouncyTap(
        scaleDown: 0.98,
        haptic: false,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
              colors: selected
                  ? [
                      p.terracottaSoft,
                      Color.lerp(p.surface, AppColors.coral, 0.14)!,
                    ]
                  : [p.surface, p.tile.withValues(alpha: 0.55)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? p.terracottaText : p.border,
              width: selected ? 2.2 : 1.2,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: AppColors.terracotta.withValues(alpha: 0.30),
                      blurRadius: 18,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : p.shadow(blur: 8, y: 3),
          ),
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  PlayerAvatar(
                    name: player.name,
                    colorIndex: colorIndex,
                    size: 46,
                  ),
                  if (selected)
                    Positioned(
                      left: -4,
                      bottom: -2,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: AppColors.terracotta,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.surface, width: 2),
                        ),
                        child: const Icon(
                          Icons.gavel_rounded,
                          color: Colors.white,
                          size: 11,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.name,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: p.ink,
                      ),
                    ),
                    if (falafelEffect != null)
                      Text(
                        falafelEffect == FalafelEffect.protection
                            ? '🛡️ محمي بفلافل'
                            : '🌶️ فلافل مخربة (-1)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: falafelEffect == FalafelEffect.protection
                              ? p.oliveText
                              : p.terracottaText,
                        ),
                      ),
                    if (peekCount > 0)
                      Text(
                        'راجع كلمتو ($peekCount×)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: p.saffronText,
                        ),
                      ),
                  ],
                ),
              ),
              AnimatedScale(
                scale: selected ? 1.12 : 1.0,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutBack,
                child: Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? p.terracottaText : p.mutedInk,
                  size: 26,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
