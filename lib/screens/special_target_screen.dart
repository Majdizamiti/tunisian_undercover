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
import 'mr_white_guess_screen.dart';
import 'result_screen.dart';

/// Shared target-selection screen for [GamePhase.revengerTarget] and
/// [GamePhase.boomerangTarget].
class SpecialTargetScreen extends StatefulWidget {
  const SpecialTargetScreen({super.key, required this.state});

  final AppState state;

  @override
  State<SpecialTargetScreen> createState() => _SpecialTargetScreenState();
}

class _SpecialTargetScreenState extends State<SpecialTargetScreen> {
  String? _selectedId;

  AppState get state => widget.state;

  void _routeNext() {
    final game = state.activeGame;
    if (game == null || !mounted) return;

    final Widget next = switch (game.phase) {
      GamePhase.mrWhiteGuess => MrWhiteGuessScreen(state: state),
      GamePhase.revengerTarget => SpecialTargetScreen(state: state),
      GamePhase.boomerangTarget => SpecialTargetScreen(state: state),
      GamePhase.finished => ResultScreen(state: state),
      _ => DiscussionScreen(state: state),
    };

    unawaited(GameAudio.instance.play(GameSfx.whoosh));
    Navigator.of(context).pushReplacement(
      gameRoute(next),
    );
  }

  Future<void> _handleHomeButton() async {
    final quit = await confirmQuitGame(context);
    if (quit && mounted) {
      state.clearActiveGame();
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final game = state.activeGame;
    if (game == null) {
      return const Scaffold(body: Center(child: Text('لا توجد جولة نشطة')));
    }

    final isRevenger = game.phase == GamePhase.revengerTarget;
    final actor = isRevenger
        ? game.pendingRevengerPlayer
        : game.pendingBoomerangPlayer;
    if (actor == null) {
      return const Scaffold(body: Center(child: Text('لا توجد حالة نشطة')));
    }

    final role = isRevenger ? SpecialRole.revenger : SpecialRole.boomerang;
    final candidates = game.livingPlayers
        .where((pl) => pl.id != actor.id)
        .toList();
    final p = context.sidi;

    Player? selected;
    for (final c in candidates) {
      if (c.id == _selectedId) {
        selected = c;
        break;
      }
    }

    return GameScaffold(
      body: Column(
        children: [
          TileDotHeader(
            title: isRevenger ? 'انتقام ${actor.name}!' : 'ردّة البوميرانج!',
            subtitle: isRevenger
                ? 'اختار لاعب يخرج مع ${actor.name}'
                : 'اختار واحد من اللي صوّتوا على ${actor.name}',
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [AppColors.midnight, role.color],
            ),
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
                  ArchedSecretCard(
                    borderColor: role.color,
                    accentColor: AppColors.saffron,
                    padding: const EdgeInsets.fromLTRB(20, 32, 20, 22),
                    child: Column(
                      children: [
                        SpecialRoleParticles(
                          role: role,
                          child: SpecialRoleImage(
                            role: role,
                            size: 88,
                            animated: true,
                            glow: true,
                            pulse: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          isRevenger
                              ? '${actor.name} طلعت المنتقمة!'
                              : '${actor.name} عندو البوميرانج!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: p.heading,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isRevenger
                              ? 'تنجم تختار لاعب آخر وتخرّجو معاها من الجولة.'
                              : 'أول مرة يتصوّت عليه يردّ التصويت على لاعب آخر (القوة تتستعمل مرة وحدة).',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: p.mutedInk,
                            fontWeight: FontWeight.w600,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (final candidate in candidates) ...[
                    FadeSlideIn(
                      key: ValueKey('target_row_${candidate.id}'),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerRight,
                            end: Alignment.centerLeft,
                            colors: candidate.id == _selectedId
                                ? [
                                    p.terracottaSoft,
                                    role.color.withValues(alpha: 0.18),
                                  ]
                                : [p.surface, p.tile.withValues(alpha: 0.55)],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: candidate.id == _selectedId
                                ? role.color
                                : p.border,
                            width: candidate.id == _selectedId ? 2.2 : 1.2,
                          ),
                          boxShadow: candidate.id == _selectedId
                              ? [
                                  BoxShadow(
                                    color: role.color.withValues(alpha: 0.30),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ]
                              : p.shadow(blur: 8, y: 3),
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () {
                            unawaited(GameAudio.instance.play(GameSfx.select));
                            setState(() => _selectedId = candidate.id);
                          },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              PlayerAvatar(
                                name: candidate.name,
                                colorIndex:
                                    state.avatarColorIndexFor(candidate),
                                size: 46,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Text(
                                  candidate.name,
                                  style: TextStyle(
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                    color: p.ink,
                                  ),
                                ),
                              ),
                              Icon(
                                candidate.id == _selectedId
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_unchecked,
                                color: candidate.id == _selectedId
                                    ? role.color
                                    : p.mutedInk,
                              ),
                            ],
                          ),
                        ),
                      ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 14),
                  GradientActionButton(
                    onPressed: selected != null
                        ? () {
                            if (isRevenger) {
                              state.resolveRevengerTarget(selected!.id);
                            } else {
                              state.resolveBoomerangTarget(selected!.id);
                            }
                            _routeNext();
                          }
                        : null,
                    gradient: LinearGradient(
                      colors: [
                        role.color,
                        Color.lerp(role.color, AppColors.ink, 0.28)!,
                      ],
                    ),
                    foregroundColor: Colors.white,
                    shadowColor: role.color,
                    icon: Icons.gavel_rounded,
                    minHeight: 56,
                    label: selected == null
                        ? 'اختار لاعب'
                        : (isRevenger
                            ? 'خرّج ${selected.name} معاك'
                            : 'ردّ التصويت على ${selected.name}'),
                  ),
                  if (isRevenger) ...[
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: () {
                        unawaited(GameAudio.instance.play(GameSfx.tap));
                        state.skipRevengerTarget();
                        _routeNext();
                      },
                      child: const Text('تخطّى الانتقام'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
