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
import 'discussion_screen.dart';

/// Undercover-style pass-the-phone reveal screen.
///
/// Players see a grid of `N` face-down mystery cards (one per player, e.g.
/// 6 players => 6 cards). On each turn, the current player picks one unclaimed
/// card of their choice; only that card flips open privately to show their
/// word. Once they tap "فهمت، خبّي البطاقة", the card closes and locks with
/// their name/avatar so no previous or future player can ever view another
/// player's word.
class RevealScreen extends StatefulWidget {
  const RevealScreen({super.key, required this.state});

  final AppState state;

  @override
  State<RevealScreen> createState() => _RevealScreenState();
}

class _RevealScreenState extends State<RevealScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  bool _isCardHidden = false;
  bool _hasShownCurrentCard = false;
  String? _trackedPlayerId;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _flipController.addStatusListener(_onFlipStatus);
    _syncStateWithActiveGame();
  }

  void _onFlipStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (!_hasShownCurrentCard || _isCardHidden) return;
    final player = state.activeGame?.currentRevealPlayer;
    if (player == null) return;
    unawaited(
      GameAudio.instance.play(GameSfx.reveal),
    );
  }

  @override
  void didUpdateWidget(covariant RevealScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncStateWithActiveGame();
  }

  @override
  void dispose() {
    _flipController.removeStatusListener(_onFlipStatus);
    _flipController.dispose();
    super.dispose();
  }

  void _syncStateWithActiveGame() {
    final game = state.activeGame;
    final player = game?.currentRevealPlayer;
    if (game == null || player == null) return;

    if (_trackedPlayerId != player.id) {
      _trackedPlayerId = player.id;
      _isCardHidden = false;
      _hasShownCurrentCard = game.hasCurrentPlayerClaimedCard;
      _flipController.value = game.hasCurrentPlayerClaimedCard ? 1.0 : 0.0;
    }
  }

  void _onPickCard(int cardIndex) {
    final game = state.activeGame;
    if (game == null || game.phase != GamePhase.reveal) return;
    if (game.hasCurrentPlayerClaimedCard || game.isCardClaimed(cardIndex)) {
      return;
    }

    triggerRoleNeutralFeedback();
    final claimedPlayer = state.claimRevealCard(cardIndex);
    if (claimedPlayer == null || !mounted) return;

    setState(() {
      _trackedPlayerId = claimedPlayer.id;
      _isCardHidden = false;
      _hasShownCurrentCard = true;
    });
    _flipController.forward(from: 0.0);
    unawaited(GameAudio.instance.play(GameSfx.cardFlip));
  }

  void _toggleCardVisibility() {
    final game = state.activeGame;
    if (game == null || !game.hasCurrentPlayerClaimedCard) return;

    triggerRoleNeutralFeedback();
    setState(() {
      _isCardHidden = !_isCardHidden;
    });
    if (_isCardHidden) {
      _flipController.reverse();
    } else {
      _flipController.forward();
    }
    unawaited(
      GameAudio.instance.play(
        _isCardHidden ? GameSfx.peek : GameSfx.cardFlip,
      ),
    );
  }

  void _onFinishCard() {
    final activeGame = state.activeGame;
    final wasLast = activeGame != null &&
        activeGame.currentRevealIndex == activeGame.players.length - 1;
    unawaited(
      GameAudio.instance.play(wasLast ? GameSfx.whoosh : GameSfx.tap),
    );
    // Immediately reset reveal animation & visibility BEFORE advancing the turn
    // so the next player's word can never be rendered for even a single frame.
    _flipController.stop();
    _flipController.value = 0.0;
    _isCardHidden = false;
    _hasShownCurrentCard = false;
    _trackedPlayerId = null;

    state.advanceReveal();
    final game = state.activeGame;
    if (game == null || !mounted) return;

    if (game.phase == GamePhase.discussion) {
      Navigator.of(context).pushReplacement(
        gameRoute(DiscussionScreen(state: state)),
      );
      return;
    }

    setState(() {
      _trackedPlayerId = game.currentRevealPlayer?.id;
    });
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
    final player = game?.currentRevealPlayer;
    if (game == null || player == null) {
      return const Scaffold(body: Center(child: Text('لا توجد جولة نشطة')));
    }

    final p = context.sidi;
    final claimedCardIndex = game.currentPlayerClaimedCardIndex;
    final isViewingCard = claimedCardIndex != null;
    final isLastPlayer = game.currentRevealIndex == game.players.length - 1;
    final remainingCards = game.cardOwners.where((owner) => owner == null).length;
    final colorIndex = state.avatarColorIndexFor(player);
    final roleInfo = player.role.revealInfo;
    final textTheme = Theme.of(context).textTheme;

    return GameScaffold(
      body: Column(
        children: [
          TileDotHeader(
            title: isViewingCard ? 'اكشف كلمتك بالسر' : 'اختار بطاقتك',
            subtitle: isViewingCard
                ? 'بطاقة ${player.name} · رقم ${claimedCardIndex + 1}'
                : 'اللاعب ${game.currentRevealIndex + 1} من ${game.cardCount} · $remainingCards بطاقات متبقية',
            leading: IconButton(
              tooltip: 'الرجوع للرئيسية',
              onPressed: _handleHomeButton,
              icon: const Icon(Icons.home_outlined, color: Colors.white),
            ),
            bottom: isViewingCard
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < game.players.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: i == game.currentRevealIndex ? 26 : 10,
                          height: 8,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            color: i <= game.currentRevealIndex
                                ? AppColors.saffron
                                : Colors.white.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                    ],
                  )
                : const PhaseRibbon(activeIndex: 0, compact: true),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FadeSlideIn(
                    key: ValueKey('${player.id}_${isViewingCard ? 'view' : 'pick'}'),
                    durationMs: 240,
                    child: Container(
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
                          color: p.accentBlue.withValues(alpha: 0.38),
                          width: 1.5,
                        ),
                        boxShadow: [
                          ...p.shadow(blur: 16, y: 6),
                          BoxShadow(
                            color: p.accentBlue.withValues(alpha: 0.16),
                            blurRadius: 22,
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
                                  isViewingCard
                                      ? 'ما تخلّي حتى حد يشوف'
                                      : 'أعطي التليفون لـ',
                                  style: TextStyle(
                                    color: p.mutedInk,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  player.name,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.headlineSmall?.copyWith(
                                    color: p.heading,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                if (!isViewingCard)
                                  Text(
                                    'اختار بطاقة من البطاقات المقلوبة تحت',
                                    style: TextStyle(
                                      color: p.accentBlue,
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
                  ),
                  const SizedBox(height: 22),
                  if (!isViewingCard)
                    _MysteryCardGrid(
                      game: game,
                      state: state,
                      onPickCard: _onPickCard,
                    )
                  else ...[
                    // Focused role-neutral 3D flipping card for ONLY the player who claimed it.
                    GestureDetector(
                      onTap: _toggleCardVisibility,
                      child: Semantics(
                        label: _isCardHidden
                            ? 'كلمتك مخبية. اضغط باش تظهرها.'
                            : (player.word == null
                                ? 'أنت مستر وايت. ما عندكش كلمة.'
                                : 'كلمتك السرية هي ${player.word}'),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final burstSize = math.min(
                              constraints.maxWidth,
                              340.0,
                            );
                            return AnimatedBuilder(
                              animation: _flipController,
                              builder: (context, _) {
                                final value = Curves.easeInOutCubic.transform(
                                  _flipController.value,
                                );
                                final angle = value * math.pi;
                                final showBack = value >= 0.5 &&
                                    !_isCardHidden &&
                                    _hasShownCurrentCard;
                                final lift =
                                    1.0 + math.sin(value * math.pi) * 0.04;

                                final card = Transform(
                                  alignment: Alignment.center,
                                  transform: Matrix4.identity()
                                    ..setEntry(3, 2, 0.0012)
                                    ..scaleByDouble(lift, lift, 1.0, 1.0)
                                    ..rotateY(angle),
                                  child: showBack
                                      ? Transform(
                                          alignment: Alignment.center,
                                          transform:
                                              Matrix4.rotationY(math.pi),
                                          child: ArchedSecretCard(
                                            backgroundColor: Color.lerp(
                                              AppColors.midnight,
                                              roleInfo.primary,
                                              0.20,
                                            ),
                                            borderColor: roleInfo.primary,
                                            accentColor: roleInfo.secondary,
                                            padding: const EdgeInsets.fromLTRB(
                                              22,
                                              48,
                                              22,
                                              42,
                                            ),
                                            child: SizedBox(
                                              width: double.infinity,
                                              child: _RevealedContent(
                                                game: game,
                                                player: player,
                                                cardNumber:
                                                    claimedCardIndex + 1,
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
                                            child: _HiddenContent(
                                              cardNumber:
                                                  claimedCardIndex + 1,
                                            ),
                                          ),
                                        ),
                                );

                                return Stack(
                                  alignment: Alignment.center,
                                  clipBehavior: Clip.none,
                                  children: [
                                    if (showBack)
                                      Positioned.fill(
                                        child: IgnorePointer(
                                            child: Center(
                                              child: Starburst(
                                                color: roleInfo.primary,
                                                size: burstSize,
                                              ),
                                            ),
                                        ),
                                      ),
                                    card,
                                  ],
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    OutlinedButton.icon(
                      onPressed: _toggleCardVisibility,
                      icon: Icon(
                        _isCardHidden
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                      ),
                      label: Text(
                        _isCardHidden ? 'أظهر الكلمة' : 'خبّي الكلمة مؤقتاً',
                      ),
                    ),
                    const SizedBox(height: 16),
                    GradientActionButton(
                      label: isLastPlayer
                          ? 'فهمت، ابدأ النقاش'
                          : 'فهمت، خبّي البطاقة',
                      icon: isLastPlayer
                          ? Icons.forum_rounded
                          : Icons.lock_rounded,
                      gradient: isLastPlayer
                          ? AppColors.goldGradient
                          : const LinearGradient(
                              colors: [AppColors.azure, AppColors.sidiBlue],
                            ),
                      foregroundColor:
                          isLastPlayer ? AppColors.ink : Colors.white,
                      shadowColor: isLastPlayer
                          ? AppColors.saffronDeep
                          : AppColors.deepBlue,
                      onPressed: _onFinishCard,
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

/// Centered responsive grid showing one face-down mystery card per player.
class _MysteryCardGrid extends StatelessWidget {
  const _MysteryCardGrid({
    required this.game,
    required this.state,
    required this.onPickCard,
  });

  final Game game;
  final AppState state;
  final ValueChanged<int> onPickCard;

  @override
  Widget build(BuildContext context) {
    final owners = game.cardOwners;
    final count = owners.length;
    final columns = count == 4 ? 2 : 3;
    const spacing = 12.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalSpacing = spacing * (columns - 1);
        final cardWidth = ((constraints.maxWidth - totalSpacing) / columns)
            .clamp(84.0, 170.0);
        final cardHeight = cardWidth * (columns == 2 ? 1.12 : 1.24);

        return Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (var i = 0; i < count; i++)
                  SizedBox(
                    width: cardWidth,
                    height: cardHeight,
                    child: owners[i] == null
                        ? _UnclaimedMysteryCard(
                            key: ValueKey('mystery_card_$i'),
                            cardNumber: i + 1,
                            onTap: () => onPickCard(i),
                          )
                        : _ClaimedMysteryCard(
                            key: ValueKey('claimed_card_$i'),
                            cardNumber: i + 1,
                            owner: owners[i]!,
                            colorIndex: state.avatarColorIndexFor(owners[i]!),
                          ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            AccentBadge(
              label: 'كل بطاقة تتفتح مرة وحدة فقط لصاحبها',
              icon: Icons.verified_user_rounded,
              backgroundColor: context.sidi.tile,
              foregroundColor: context.sidi.heading,
            ),
          ],
        );
      },
    );
  }
}

/// Identical role-neutral face-down mystery card that the current player can pick.
class _UnclaimedMysteryCard extends StatelessWidget {
  const _UnclaimedMysteryCard({
    super.key,
    required this.cardNumber,
    required this.onTap,
  });

  final int cardNumber;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return BouncyTap(
      onTap: onTap,
      scaleDown: 0.94,
      haptic: false,
      child: Semantics(
        button: true,
        label: 'بطاقة سرية رقم $cardNumber',
        hint: 'اضغط باش تختار البطاقة هذي وتشوف كلمتك',
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.sidiBlue, AppColors.deepBlue],
            ),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(42),
              bottom: Radius.circular(18),
            ),
            border: Border.all(color: AppColors.saffron, width: 2.2),
            boxShadow: [
              BoxShadow(
                color: AppColors.deepBlue.withValues(alpha: 0.28),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
              BoxShadow(
                color: AppColors.saffron.withValues(alpha: 0.22),
                blurRadius: 16,
                spreadRadius: -4,
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(37),
                        bottom: Radius.circular(13),
                      ),
                      border: Border.all(
                        color: AppColors.saffron.withValues(alpha: 0.35),
                        width: 1.1,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$cardNumber',
                    style: const TextStyle(
                      color: AppColors.saffron,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.saffron.withValues(alpha: 0.85),
                        width: 1.8,
                      ),
                    ),
                    child: const Center(
                      child: Text(
                        '؟',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppColors.saffron,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'اختارني',
                    style: TextStyle(
                      color: Color(0xFFDCEBFF),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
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

/// Locked card already taken by a previous player. Never reveals role or word.
class _ClaimedMysteryCard extends StatelessWidget {
  const _ClaimedMysteryCard({
    super.key,
    required this.cardNumber,
    required this.owner,
    required this.colorIndex,
  });

  final int cardNumber;
  final Player owner;
  final int colorIndex;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    return Semantics(
      enabled: false,
      label: 'البطاقة رقم $cardNumber اختارها ${owner.name}',
      child: Opacity(
        opacity: 0.78,
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                p.accentBlue.withValues(alpha: 0.20),
                p.tile,
              ],
            ),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(42),
              bottom: Radius.circular(18),
            ),
            border: Border.all(
              color: p.accentBlue.withValues(alpha: 0.38),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: p.accentBlue.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.lock_rounded,
                    size: 13,
                    color: p.mutedInk,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    '#$cardNumber',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: p.mutedInk,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              PlayerAvatar(
                name: owner.name,
                colorIndex: colorIndex,
                size: 38,
              ),
              const SizedBox(height: 6),
              Text(
                owner.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: p.heading,
                ),
              ),
              const SizedBox(height: 2),
              Icon(
                Icons.check_circle_rounded,
                size: 15,
                color: p.oliveText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HiddenContent extends StatelessWidget {
  const _HiddenContent({required this.cardNumber});

  final int cardNumber;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.14),
            shape: BoxShape.circle,
            border: Border.all(
              color: AppColors.saffron.withValues(alpha: 0.85),
              width: 2.5,
            ),
          ),
          child: const Icon(
            Icons.visibility_off_rounded,
            size: 40,
            color: AppColors.saffron,
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'بطاقة رقم $cardNumber مخبية',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'اضغط على البطاقة باش تظهر كلمتك',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFFDCEBFF),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _RevealedContent extends StatelessWidget {
  const _RevealedContent({
    required this.game,
    required this.player,
    required this.cardNumber,
  });

  final Game game;
  final Player player;
  final int cardNumber;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final hasWord = player.word != null;
    final specials = game.specialRolesFor(player.id);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AccentBadge(
          label: 'كلمتك السرية · بطاقة #$cardNumber',
          backgroundColor: p.tile,
          foregroundColor: p.heading,
          icon: Icons.key_rounded,
        ),
        const SizedBox(height: 22),
        Text(
          hasWord ? player.word! : 'ما عندكش كلمة!',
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
              ? (player.arabizi ?? 'احفظها مليح وما تقولهاش مباشرة')
              : 'أنت مستر وايت — اسمع التلميحات وحاول تفهم الكلمة',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            color: p.mutedInk,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (specials.isNotEmpty) ...[
          const SizedBox(height: 16),
          Divider(color: p.border, height: 1),
          const SizedBox(height: 12),
          for (final role in specials) ...[
            Builder(
              builder: (context) {
                String label = role.info.name;
                if (role == SpecialRole.lovers) {
                  final partner = game.loverPartnerOf(player.id);
                  if (partner != null) {
                    label = '${role.info.name} · مع ${partner.name}';
                  }
                } else if (role == SpecialRole.duelists) {
                  final opponent = game.duelistOpponentOf(player.id);
                  if (opponent != null) {
                    label = '${role.info.name} · ضد ${opponent.name}';
                  }
                }
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SpecialRoleParticles(
                    role: role,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: role.color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: role.color.withValues(alpha: 0.5),
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          SpecialRoleImage(
                            role: role,
                            size: 48,
                            animated: true,
                            glow: true,
                            pulse: true,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: role.color,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  role.info.shortDescription,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.mutedInk,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ],
    );
  }
}
