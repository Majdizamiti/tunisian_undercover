import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../data/word_pack.dart';
import '../game.dart';
import '../services/game_audio.dart';
import '../theme/app_colors.dart';
import '../theme/game_fx.dart';
import '../theme/sidi_bou_widgets.dart';
import 'adult_age_gate_screen.dart';
import 'discussion_screen.dart';
import 'mr_white_guess_screen.dart';
import 'packs_screen.dart';
import 'result_screen.dart';
import 'reveal_screen.dart';
import 'scoreboard_screen.dart';
import 'setup_screen.dart';
import 'special_target_screen.dart';
import 'vote_screen.dart';

/// Party-game poster Home screen with an animated Sidi Bou Said hero,
/// orbiting emblem, mode cards, resume banner, rules sheet and golden Play CTA.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});

  final AppState state;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  double _emblemTurns = 0;

  AppState get state => widget.state;

  Future<void> _onSelectAdult() async {
    unawaited(GameAudio.instance.play(GameSfx.select));
    if (state.trySelectMode(PackMode.adult)) return;
    final optedIn = await AdultAgeGateScreen.show(context);
    if (optedIn && mounted) {
      state.enableAdultMode();
      unawaited(GameAudio.instance.play(GameSfx.sparkle));
    }
  }

  void _startGame() {
    unawaited(GameAudio.instance.play(GameSfx.start));
    Navigator.of(context).push(gameRoute(SetupScreen(state: state)));
  }

  void _openPacks() {
    unawaited(GameAudio.instance.play(GameSfx.whoosh));
    Navigator.of(context).push(gameRoute(PacksScreen(state: state)));
  }

  void _resumeGame() {
    final game = state.activeGame;
    if (game == null) return;
    unawaited(GameAudio.instance.play(GameSfx.select));
    final Widget page = switch (game.phase) {
      GamePhase.reveal => RevealScreen(state: state),
      GamePhase.discussion => DiscussionScreen(state: state),
      GamePhase.vote => VoteScreen(state: state),
      GamePhase.mrWhiteGuess => MrWhiteGuessScreen(state: state),
      GamePhase.revengerTarget => SpecialTargetScreen(state: state),
      GamePhase.boomerangTarget => SpecialTargetScreen(state: state),
      GamePhase.finished => ResultScreen(state: state),
    };
    Navigator.of(context).push(gameRoute(page));
  }

  void _toggleSound() {
    final next = !state.soundEnabled;
    HapticFeedback.selectionClick();
    state.setSoundEnabled(next);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1500),
          content: Row(
            children: [
              Icon(
                next ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                color: next ? AppColors.saffron : Colors.white70,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  next
                      ? 'المؤثرات الصوتية تولّت مفعّلة'
                      : 'المؤثرات الصوتية تولّت مقفولة',
                ),
              ),
            ],
          ),
        ),
      );
  }

  void _showRulesSheet() {
    unawaited(GameAudio.instance.play(GameSfx.whoosh));
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final p = context.sidi;
        return Container(
          decoration: BoxDecoration(
            color: p.wall,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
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
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: AppColors.goldGradient,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.saffron.withValues(alpha: 0.45),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.ink,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'كيفاش تلعب؟',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: p.heading,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const FadeSlideIn(
                child: _RuleStepCard(
                  number: '1',
                  title: 'اكشف كلمتك بالسر',
                  body:
                      'مرّر التليفون. كل لاعب يختار بطاقة من البطاقات المقلوبة. المدنيين ياخذو نفس الكلمة، الدخيل ياخذ كلمة قريبة، ومستر وايت بلاش كلمة.',
                  color: AppColors.sidiBlue,
                  icon: Icons.style_rounded,
                ),
              ),
              const SizedBox(height: 10),
              const FadeSlideIn(
                delayMs: 70,
                child: _RuleStepCard(
                  number: '2',
                  title: 'اعطي تلميح واحد',
                  body:
                      'كل لاعب يحكي تلميح قصير بالترتيب من غير ما ينطق الكلمة نفسها.',
                  color: AppColors.saffronDeep,
                  icon: Icons.record_voice_over_rounded,
                ),
              ),
              const SizedBox(height: 10),
              const FadeSlideIn(
                delayMs: 140,
                child: _RuleStepCard(
                  number: '3',
                  title: 'صوّت واكتشف الدخيل',
                  body:
                      'خرّجوا اللي تشكّوا فيه. التعادل ما يخرج حد. لو مستر وايت خرج عندو فرصة يخمن الكلمة!',
                  color: AppColors.terracotta,
                  icon: Icons.how_to_vote_rounded,
                ),
              ),
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: () {
                  unawaited(GameAudio.instance.play(GameSfx.select));
                  Navigator.of(context).pop();
                },
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Text('فهمت، هيا نلعبوا!'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final p = context.sidi;
        final textTheme = Theme.of(context).textTheme;
        final simplePacks = state.builtInPacksForMode(PackMode.simple);
        final totalSimpleWords =
            simplePacks.fold<int>(0, (sum, pack) => sum + pack.wordCount);
        final activeGame = state.activeGame;

        return GameScaffold(
      body: Column(
        children: [
          TileDotHeader(
            title: 'شكون الدخيل؟',
            subtitle: 'لعبة الكلمة السرية بالدارجة التونسية',
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (Navigator.of(context).canPop())
                  IconButton(
                    tooltip: 'الرجوع للصفحة الرئيسية',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  ),
                _SoundControl(
                  enabled: state.soundEnabled,
                  onTap: _toggleSound,
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: state.isDarkMode
                      ? 'ثيم أزرق ملكي'
                      : 'ثيم بنفسجي ليلي',
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    unawaited(GameAudio.instance.play(GameSfx.select));
                    state.toggleDarkMode();
                  },
                  icon: Icon(
                    state.isDarkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                    color: AppColors.saffron,
                  ),
                ),
                IconButton(
                  tooltip: 'كيفاش تلعب؟',
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    _showRulesSheet();
                  },
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
            bottom: Column(
              children: [
                _HeroEmblem(
                  turns: _emblemTurns,
                  onTap: () {
                    setState(() => _emblemTurns += 1);
                    unawaited(GameAudio.instance.play(GameSfx.sparkle));
                  },
                ),
                const SizedBox(height: 10),
                const Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _HeroChip(icon: Icons.groups_rounded, label: '3–12 لاعب'),
                    _HeroChip(icon: Icons.wifi_off_rounded, label: 'أوفلاين'),
                    _HeroChip(
                      icon: Icons.translate_rounded,
                      label: 'دارجة تونسية',
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 34),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.loadError != null)
                    Card(
                      color: p.terracottaSoft,
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          children: [
                            Text(
                              'صار مشكل في تحميل حزم الكلمات',
                              style: textTheme.titleMedium?.copyWith(
                                color: p.terracottaText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              state.loadError!,
                              textAlign: TextAlign.center,
                              style: textTheme.bodySmall,
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () => state.loadPacks(force: true),
                              icon: const Icon(Icons.refresh),
                              label: const Text('عاود جرّب'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    FadeSlideIn(
                      delayMs: 40,
                      child: Row(
                        children: [
                          Expanded(
                            child: _StatCard(
                              icon: Icons.groups_rounded,
                              value: const Text('3–12'),
                              label: 'لاعب',
                              color: p.accentBlue,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatCard(
                              icon: Icons.style_rounded,
                              value: AnimatedCount(
                                value: totalSimpleWords,
                                delayMs: 120,
                                style: TextStyle(
                                  fontWeight: FontWeight.w900,
                                  fontSize: 17,
                                  color: p.saffronText,
                                ),
                              ),
                              label: 'كلمة تونسية',
                              color: p.saffronText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _StatCard(
                              icon: Icons.bolt_rounded,
                              value: const Text('100%'),
                              label: 'أوفلاين',
                              color: p.oliveText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    FadeSlideIn(
                      delayMs: 90,
                      child: ContentModeSelector(
                        isAdultSelected: state.selectedMode == PackMode.adult,
                        adultUnlocked: state.adultModeOptedIn,
                        onSelectSimple: () {
                          unawaited(GameAudio.instance.play(GameSfx.select));
                          state.trySelectMode(PackMode.simple);
                        },
                        onSelectAdult: _onSelectAdult,
                      ),
                    ),
                    if (state.adultModeOptedIn) ...[
                      const SizedBox(height: 2),
                      Align(
                        alignment: Alignment.center,
                        child: TextButton.icon(
                          onPressed: state.disableAdultMode,
                          icon: const Icon(Icons.lock_outline_rounded, size: 18),
                          label: const Text('أغلق وضع +18'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (activeGame != null &&
                        activeGame.phase != GamePhase.finished) ...[
                      FadeSlideIn(
                        delayMs: 110,
                        child: _ResumeBanner(
                          game: activeGame,
                          onTap: _resumeGame,
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    FadeSlideIn(
                      delayMs: 140,
                      child: GradientActionButton(
                        label: 'إلعب',
                        icon: Icons.play_arrow_rounded,
                        gradient: AppColors.goldGradient,
                        foregroundColor: AppColors.ink,
                        shadowColor: AppColors.saffronDeep,
                        minHeight: 64,
                        onPressed: _startGame,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FadeSlideIn(
                      delayMs: 180,
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 56),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              onPressed: _openPacks,
                              icon: const Icon(Icons.auto_stories_rounded),
                              label: const Text('كلماتي والحزم'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 56),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                              ),
                              onPressed: () {
                                unawaited(GameAudio.instance.play(GameSfx.whoosh));
                                Navigator.of(context).push(
                                  gameRoute(ScoreboardScreen(state: state)),
                                );
                              },
                              icon: const Icon(Icons.emoji_events_rounded, color: AppColors.saffron),
                              label: const Text('جدول النقاط'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    FadeSlideIn(
                      delayMs: 220,
                      child: Card(
                        color: p.tile,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(color: p.border),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: _showRulesSheet,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: [AppColors.azure, AppColors.sidiBlue],
                                    ),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.sidiBlue
                                            .withValues(alpha: 0.35),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.tips_and_updates_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'أول مرة تلعبوها؟',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w900,
                                          color: p.heading,
                                        ),
                                      ),
                                      Text(
                                        'شوف القواعد في 3 خطوات بسيطة',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: p.mutedInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_left_rounded,
                                  color: p.heading,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
      },
    );
  }
}

/// Explicit sound toggle pill showing whether effects are on or muted, so the
/// control can never be mistaken for a "play sound" button.
class _SoundControl extends StatelessWidget {
  const _SoundControl({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = enabled ? AppColors.saffron : Colors.white70;
    return Semantics(
      button: true,
      toggled: enabled,
      label: enabled
          ? 'المؤثرات الصوتية مفعّلة. اضغط لغلق الصوت.'
          : 'المؤثرات الصوتية مقفولة. اضغط لتشغيل الصوت.',
      child: BouncyTap(
        onTap: onTap,
        haptic: false,
        scaleDown: 0.93,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                enabled
                    ? Icons.volume_up_rounded
                    : Icons.volume_off_rounded,
                color: accent,
                size: 20,
              ),
              const SizedBox(width: 6),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'الصوت',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    enabled ? 'مفعّل' : 'مقفول',
                    style: TextStyle(
                      color: accent,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive hero emblem with glowing halo rings and orbiting party icons.
class _HeroEmblem extends StatelessWidget {
  const _HeroEmblem({required this.turns, required this.onTap});

  final double turns;
  final VoidCallback onTap;

  static const _orbitIcons = [
    Icons.theater_comedy_rounded,
    Icons.key_rounded,
    Icons.how_to_vote_rounded,
  ];
  static const _orbitColors = [
    AppColors.saffron,
    Color(0xFFFFE38A),
    Color(0xFFFF9E8A),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 190,
      height: 132,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // Expanding welcome pulse ring (one-shot).
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 1500),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) {
              final size = 98 + t * 74;
              return IgnorePointer(
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.saffron.withValues(alpha: (1 - t) * 0.55),
                      width: 2.2,
                    ),
                  ),
                ),
              );
            },
          ),
          Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  AppColors.saffron.withValues(alpha: 0.26),
                  AppColors.saffron.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          // Orbiting mini badges.
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 4600),
            curve: Curves.easeInOut,
            builder: (context, t, _) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  for (var i = 0; i < _orbitIcons.length; i++)
                    _orbitingBadge(i, t),
                ],
              );
            },
          ),
          BouncyTap(
            scaleDown: 0.90,
            haptic: false,
            onTap: onTap,
            child: AnimatedRotation(
              turns: turns,
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutBack,
              child: const MaskEmblem(size: 122),
            ),
          ),
        ],
      ),
    );
  }

  Widget _orbitingBadge(int index, double progress) {
    const radius = 64.0;
    final angle = progress * math.pi * 2 + index * (math.pi * 2 / 3);
    final dx = math.cos(angle) * radius;
    final dy = math.sin(angle) * radius * 0.62;
    return Transform.translate(
      offset: Offset(dx, dy),
      child: ExcludeSemantics(
        child: Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.35),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: _orbitColors[index].withValues(alpha: 0.45),
                blurRadius: 10,
              ),
            ],
          ),
          child: Icon(
            _orbitIcons[index],
            size: 13,
            color: _orbitColors[index],
          ),
        ),
      ),
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.saffron),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final Widget value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.border),
        boxShadow: p.shadow(blur: 10, y: 4),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                DefaultTextStyle.merge(
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    color: color,
                    height: 1.1,
                  ),
                  child: value,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: p.mutedInk,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResumeBanner extends StatelessWidget {
  const _ResumeBanner({required this.game, required this.onTap});

  final Game game;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final phaseLabel = switch (game.phase) {
      GamePhase.reveal => 'كشف البطاقات',
      GamePhase.discussion => 'النقاش',
      GamePhase.vote => 'التصويت',
      GamePhase.mrWhiteGuess => 'تخمين مستر وايت',
      GamePhase.revengerTarget => 'انتقام المنتقمة',
      GamePhase.boomerangTarget => 'ردّة البوميرانج',
      GamePhase.finished => 'النتيجة',
    };

    return BouncyTap(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [AppColors.sidiBlue, AppColors.deepBlue, AppColors.midnight],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.azure.withValues(alpha: 0.55),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.deepBlue.withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.saffron.withValues(alpha: 0.18),
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.saffron, width: 1.4),
              ),
              child: const Icon(
                Icons.play_circle_fill_rounded,
                color: AppColors.saffron,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'استئناف الجولة الحالية (الجولة ${game.round})',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      WaveDots(color: AppColors.saffron, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        phaseLabel,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.78),
                          fontWeight: FontWeight.w700,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_left_rounded,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ],
        ),
      ),
    );
  }
}

class _RuleStepCard extends StatelessWidget {
  const _RuleStepCard({
    required this.number,
    required this.title,
    required this.body,
    required this.color,
    required this.icon,
  });

  final String number;
  final String title;
  final String body;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color.withValues(alpha: 0.35), width: 1.4),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    color.withValues(alpha: 0.28),
                    color.withValues(alpha: 0.12),
                  ],
                ),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: color.withValues(alpha: 0.4)),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, color: color, size: 23),
                  Positioned(
                    top: 2,
                    right: 4,
                    child: Text(
                      number,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: p.heading.withValues(alpha: 0.65),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: p.heading,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    body,
                    style: TextStyle(
                      fontSize: 13,
                      color: p.mutedInk,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
