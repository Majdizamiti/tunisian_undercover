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

/// Launches the "Forgot my word" declaration sheet and private single-card reveal.
///
/// The player must declare themselves first; their request is recorded in [Game]
/// so everyone knows who re-checked their card, and only that player's card
/// can be revealed.
class ForgotWordFlow {
  const ForgotWordFlow._();

  static Future<void> show(BuildContext context, AppState state) async {
    final game = state.activeGame;
    if (game == null) return;
    final living = game.livingPlayers;
    if (living.isEmpty) return;

    unawaited(GameAudio.instance.play(GameSfx.whoosh));
    final selected = await showModalBottomSheet<Player>(
      context: context,
      isScrollControlled: true,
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
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(sheetContext).size.height * 0.78,
              ),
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
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.help_outline_rounded, color: p.saffronText),
                      const SizedBox(width: 8),
                      Text(
                        'نسيت كلمتك؟',
                        style: Theme.of(sheetContext)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(
                              color: p.heading,
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'اختار اسمك باش يتسجّل قدّام الكل وتنجم تشوف بطاقتك وحدك فقط.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: p.mutedInk,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: living.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final player = living[index];
                        final peekCount = game.wordPeekCountFor(player.id);
                        return Card(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () => Navigator.of(sheetContext).pop(player),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  PlayerAvatar(
                                    name: player.name,
                                    colorIndex:
                                        state.avatarColorIndexFor(player),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      player.name,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                        color: p.ink,
                                      ),
                                    ),
                                  ),
                                  if (peekCount > 0) ...[
                                    AccentBadge(
                                      label: 'راجعها $peekCount×',
                                      icon: Icons.visibility_rounded,
                                      backgroundColor: p.saffronSoft,
                                      foregroundColor: p.saffronText,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Icon(
                                    Icons.chevron_left_rounded,
                                    color: p.mutedInk,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('إلغاء'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (selected == null || !context.mounted) return;

    // Record the public declaration before opening the private reveal screen.
    final declaredPlayer = state.recordWordPeek(selected.id) ?? selected;
    if (!context.mounted) return;
    unawaited(GameAudio.instance.play(GameSfx.peek));

    await Navigator.of(context).push<void>(
      gameRoute(
        ForgotWordRevealScreen(
          state: state,
          player: declaredPlayer,
        ),
      ),
    );
  }
}

/// Private single-player card re-check screen shown strictly for [player].
class ForgotWordRevealScreen extends StatefulWidget {
  const ForgotWordRevealScreen({
    super.key,
    required this.state,
    required this.player,
  });

  final AppState state;
  final Player player;

  @override
  State<ForgotWordRevealScreen> createState() => _ForgotWordRevealScreenState();
}

class _ForgotWordRevealScreenState extends State<ForgotWordRevealScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  bool _isRevealed = false;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  void _toggleReveal() {
    triggerRoleNeutralFeedback();
    setState(() => _isRevealed = !_isRevealed);
    if (_isRevealed) {
      _flipController.forward();
      unawaited(GameAudio.instance.play(GameSfx.cardFlip));
    } else {
      _flipController.reverse();
      unawaited(GameAudio.instance.play(GameSfx.peek));
    }
  }

  void _closeAndHide() {
    unawaited(GameAudio.instance.play(GameSfx.tap));
    _flipController.stop();
    _flipController.value = 0.0;
    _isRevealed = false;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final player = widget.player;
    final peekCount = widget.state.activeGame?.wordPeekCountFor(player.id) ?? 1;
    final colorIndex = widget.state.avatarColorIndexFor(player);
    final hasWord = player.word != null;

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          _flipController.stop();
          _flipController.value = 0.0;
        }
      },
      child: GameScaffold(
        body: Column(
          children: [
            TileDotHeader(
              title: 'مراجعة البطاقة',
              subtitle: 'خاصة بـ ${player.name} فقط',
              leading: IconButton(
                tooltip: 'إغلاق',
                onPressed: _closeAndHide,
                icon: const Icon(Icons.close_rounded, color: Colors.white),
              ),
              bottom: Column(
                children: [
                  const PhaseRibbon(activeIndex: 1, compact: true),
                  const SizedBox(height: 8),
                  AccentBadge(
                    label:
                        'تم الإعلان للجميع إنو ${player.name} نسى كلمتو ($peekCount×)',
                    icon: Icons.campaign_rounded,
                    backgroundColor: AppColors.saffron,
                    foregroundColor: AppColors.ink,
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                          colors: [
                            p.surface,
                            p.surface,
                            p.accentBlue.withValues(alpha: 0.12),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: p.accentBlue.withValues(alpha: 0.36),
                          width: 1.5,
                        ),
                        boxShadow: [
                          ...p.shadow(blur: 14, y: 5),
                          BoxShadow(
                            color: p.accentBlue.withValues(alpha: 0.15),
                            blurRadius: 20,
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          PlayerAvatar(
                            name: player.name,
                            colorIndex: colorIndex,
                            size: 54,
                            highlighted: true,
                          ),
                          const SizedBox(width: 14),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'أعطي التليفون لـ',
                                  style: TextStyle(
                                    color: p.mutedInk,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  player.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(
                                        color: p.heading,
                                        fontWeight: FontWeight.w900,
                                      ),
                                ),
                                Text(
                                  'مسموح فقط لـ ${player.name} يشوف البطاقة هذي',
                                  style: TextStyle(
                                    color: p.terracottaText,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Stack(
                      alignment: Alignment.center,
                      clipBehavior: Clip.none,
                      children: [
                        if (_isRevealed)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Center(
                                child: Starburst(
                                  color: AppColors.saffron,
                                  size: 320,
                                  durationMs: 850,
                                ),
                              ),
                            ),
                          ),
                        GestureDetector(
                          onTap: _toggleReveal,
                      child: Semantics(
                        label: _isRevealed
                            ? (hasWord
                                ? 'كلمتك السرية هي ${player.word}'
                                : 'أنت مستر وايت. ما عندكش كلمة.')
                            : 'اضغط باش تظهر بطاقة ${player.name} فقط',
                        child: AnimatedBuilder(
                          animation: _flipController,
                          builder: (context, _) {
                            final value = Curves.easeInOutCubic.transform(
                              _flipController.value,
                            );
                            final angle = value * math.pi;
                            final showBack = value >= 0.5 && _isRevealed;
                            final lift = 1.0 + math.sin(value * math.pi) * 0.04;

                            return Transform(
                              alignment: Alignment.center,
                              transform: Matrix4.identity()
                                ..setEntry(3, 2, 0.0012)
                                ..scaleByDouble(lift, lift, 1.0, 1.0)
                                ..rotateY(angle),
                              child: showBack
                                  ? Transform(
                                      alignment: Alignment.center,
                                      transform: Matrix4.rotationY(math.pi),
                                      child: ArchedSecretCard(
                                        backgroundColor: p.surface,
                                        borderColor: p.accentBlue,
                                        accentColor: AppColors.saffron,
                                        padding: const EdgeInsets.fromLTRB(
                                          22,
                                          48,
                                          22,
                                          42,
                                        ),
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              AccentBadge(
                                                label: 'بطاقة ${player.name}',
                                                backgroundColor: p.tile,
                                                foregroundColor: p.heading,
                                                icon: Icons.key_rounded,
                                              ),
                                              const SizedBox(height: 22),
                                              Text(
                                                hasWord
                                                    ? player.word!
                                                    : 'ما عندكش كلمة!',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 34,
                                                  fontWeight: FontWeight.w900,
                                                  color: p.heading,
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                              Text(
                                                hasWord
                                                    ? (player.arabizi ??
                                                        'احفظها مليح وما تقولهاش مباشرة')
                                                    : 'أنت مستر وايت — اسمع التلميحات وحاول تفهم الكلمة',
                                                textAlign: TextAlign.center,
                                                style: TextStyle(
                                                  fontSize: 15,
                                                  color: p.mutedInk,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              if (widget.state.activeGame != null) ...[
                                                for (final role in widget
                                                    .state.activeGame!
                                                    .specialRolesFor(player.id)) ...[
                                                  const SizedBox(height: 8),
                                                  SpecialRoleBadgeImage(
                                                    role: role,
                                                    labelOverride: switch (role) {
                                                      SpecialRole.lovers =>
                                                        '${role.info.name} · مع ${widget.state.activeGame!.loverPartnerOf(player.id)?.name ?? ''}',
                                                      SpecialRole.duelists =>
                                                        '${role.info.name} · ضد ${widget.state.activeGame!.duelistOpponentOf(player.id)?.name ?? ''}',
                                                      _ => role.info.name,
                                                    },
                                                  ),
                                                ],
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    )
                                  : ArchedSecretCard(
                                      backgroundColor: AppColors.deepBlue,
                                      borderColor: AppColors.saffron,
                                      accentColor: AppColors.saffron,
                                      padding: const EdgeInsets.fromLTRB(
                                        22,
                                        48,
                                        22,
                                        42,
                                      ),
                                      child: SizedBox(
                                        width: double.infinity,
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 88,
                                              height: 88,
                                              decoration: BoxDecoration(
                                                color: Colors.white
                                                    .withValues(alpha: 0.14),
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color: AppColors.saffron
                                                      .withValues(alpha: 0.85),
                                                  width: 2.5,
                                                ),
                                              ),
                                              child: const Icon(
                                                Icons.lock_person_rounded,
                                                size: 42,
                                                color: AppColors.saffron,
                                              ),
                                            ),
                                            const SizedBox(height: 20),
                                            Text(
                                              'بطاقة ${player.name} مقفولة',
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                fontSize: 22,
                                                fontWeight: FontWeight.w900,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            const Text(
                                              'كان إنت صاحب البطاقة انزل الزر اللي تحت',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 14,
                                                color: Color(0xFFDCEBFF),
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                            );
                          },
                        ),
                      ),
                      ),
                    ],
                    ),
                    const SizedBox(height: 20),
                    if (!_isRevealed)
                      GradientActionButton(
                        label: 'أنا ${player.name} — أظهر بطاقتي',
                        icon: Icons.visibility_rounded,
                        gradient: const LinearGradient(
                          colors: [AppColors.azure, AppColors.sidiBlue],
                        ),
                        foregroundColor: Colors.white,
                        shadowColor: AppColors.deepBlue,
                        onPressed: _toggleReveal,
                      )
                    else ...[
                      OutlinedButton.icon(
                        onPressed: _toggleReveal,
                        icon: const Icon(Icons.visibility_off_rounded),
                        label: const Text('خبّي الكلمة مؤقتاً'),
                      ),
                      const SizedBox(height: 12),
                      GradientActionButton(
                        label: 'فهمت، خبّي البطاقة',
                        icon: Icons.lock_rounded,
                        gradient: AppColors.goldGradient,
                        foregroundColor: AppColors.ink,
                        shadowColor: AppColors.saffronDeep,
                        onPressed: _closeAndHide,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
