import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';
import '../game.dart';
import '../services/game_audio.dart';
import '../theme/app_colors.dart';
import '../theme/game_fx.dart';
import '../theme/sidi_bou_widgets.dart';
import '../theme/special_role_ui.dart';
import 'forgot_word_screen.dart';
import 'vote_screen.dart';

/// Interactive Discussion screen with tap-to-check speaking tracker and
/// optional party countdown timer.
class DiscussionScreen extends StatefulWidget {
  const DiscussionScreen({super.key, required this.state});

  final AppState state;

  @override
  State<DiscussionScreen> createState() => _DiscussionScreenState();
}

class _DiscussionScreenState extends State<DiscussionScreen> {
  final Set<String> _spokenPlayerIds = {};
  Timer? _timer;
  int _selectedPresetSeconds = 90;
  int _remainingSeconds = 90;
  bool _timerRunning = false;

  AppState get state => widget.state;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _togglePlayerSpoken(String playerId) {
    setState(() {
      if (!_spokenPlayerIds.add(playerId)) {
        _spokenPlayerIds.remove(playerId);
      }
    });
  }

  void _selectPreset(int seconds) {
    _timer?.cancel();
    unawaited(GameAudio.instance.play(GameSfx.select));
    setState(() {
      _selectedPresetSeconds = seconds;
      _remainingSeconds = seconds;
      _timerRunning = false;
    });
  }

  void _toggleTimer() {
    if (_timerRunning) {
      _timer?.cancel();
      unawaited(GameAudio.instance.play(GameSfx.tap));
      setState(() => _timerRunning = false);
      return;
    }

    if (_remainingSeconds <= 0) {
      _remainingSeconds = _selectedPresetSeconds;
    }

    unawaited(GameAudio.instance.play(GameSfx.start));
    setState(() => _timerRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        triggerRoleNeutralFeedback();
        unawaited(GameAudio.instance.play(GameSfx.timeUp));
        setState(() {
          _remainingSeconds = 0;
          _timerRunning = false;
        });
      } else {
        setState(() => _remainingSeconds--);
        if (_remainingSeconds <= 10) {
          unawaited(GameAudio.instance.play(GameSfx.tick));
        }
      }
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    unawaited(GameAudio.instance.play(GameSfx.tap));
    setState(() {
      _remainingSeconds = _selectedPresetSeconds;
      _timerRunning = false;
    });
  }

  void _resetSpokenChecks() {
    setState(() {
      _spokenPlayerIds.clear();
    });
  }

  void _shuffleSpeakerOrder() {
    unawaited(GameAudio.instance.play(GameSfx.whoosh));
    state.shuffleSpeakingOrder();
    setState(() {
      _spokenPlayerIds.clear();
    });
  }

  Future<void> _handleHomeButton() async {
    final quit = await confirmQuitGame(context);
    if (quit && mounted) {
      _timer?.cancel();
      state.clearActiveGame();
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  String _formatClock(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final game = state.activeGame;
    if (game == null) {
      return const Scaffold(body: Center(child: Text('لا توجد جولة نشطة')));
    }

    final p = context.sidi;
    final speakingOrder = game.speakingOrder;
    final lastEliminated = game.lastEliminatedPlayer;
    final lastPeekPlayer = game.lastWordPeekPlayer;
    final spokenCount = speakingOrder
        .where((pl) => _spokenPlayerIds.contains(pl.id))
        .length;
    final isLowTime = _remainingSeconds <= 10 && _remainingSeconds > 0;

    return GameScaffold(
      body: Column(
        children: [
          TileDotHeader(
            title: 'وقت النقاش',
            subtitle: 'الجولة ${game.round} · ${game.livingPlayers.length} لاعبين في اللعبة',
            leading: IconButton(
              tooltip: 'الرجوع للرئيسية',
              onPressed: _handleHomeButton,
              icon: const Icon(Icons.home_outlined, color: Colors.white),
            ),
            bottom: Column(
              children: [
                const PhaseRibbon(activeIndex: 1, compact: true),
                const SizedBox(height: 8),
                AccentBadge(
                  label: 'كل واحد يعطي تلميح واحد بلاش ما يقول الكلمة',
                  icon: Icons.record_voice_over_rounded,
                  backgroundColor: AppColors.saffron,
                  foregroundColor: AppColors.ink,
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (game.lastEventWasTie)
                    FadeSlideIn(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Card(
                          color: p.saffronSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: const BorderSide(color: AppColors.saffron, width: 1.6),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(Icons.balance_rounded, color: p.saffronText),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'التصويت اللي فات طلع تعادل — ما خرج حتى حد.',
                                    style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (lastEliminated != null)
                    FadeSlideIn(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Card(
                          color: p.terracottaSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(color: p.terracottaText, width: 1.6),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(Icons.person_off_rounded, color: p.terracottaText),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    'خرج ${lastEliminated.name} في الجولة اللي فاتت.',
                                    style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (lastPeekPlayer != null && lastPeekPlayer.isAlive)
                    FadeSlideIn(
                      key: ValueKey('peek_banner_${lastPeekPlayer.id}_${game.wordPeekCountFor(lastPeekPlayer.id)}'),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Card(
                          color: p.saffronSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: const BorderSide(color: AppColors.saffron, width: 1.5),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(Icons.campaign_rounded, color: p.saffronText),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    '${lastPeekPlayer.name} أعلن إنّو نسى كلمتو وعاود شاف بطاقتو (${game.wordPeekCountFor(lastPeekPlayer.id)}×).',
                                    style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (game.latestEvents.isNotEmpty) ...[
                    for (final event in game.latestEvents)
                      FadeSlideIn(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Card(
                            color: p.tile,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                              side: BorderSide(color: p.accentBlue, width: 1.4),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(
                                event,
                                style: TextStyle(
                                  color: p.heading,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                  if (game.goddessPlayer != null)
                    FadeSlideIn(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          color: p.saffronSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: SpecialRole.goddessOfJustice.color,
                              width: 1.4,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                SpecialRoleImage(
                                  role: SpecialRole.goddessOfJustice,
                                  size: 44,
                                  animated: true,
                                  glow: true,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'آلهة العدل: ${game.goddessPlayer!.name} — تكسر أي تعادل'
                                    '${game.goddessPlayer!.isEliminated ? " (حتى بعد خروجها)" : ""}.',
                                    style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (game.mrMemePlayer != null)
                    FadeSlideIn(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          color: SpecialRole.mrMeme.color.withValues(alpha: p.isDark ? 0.22 : 0.10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: SpecialRole.mrMeme.color,
                              width: 1.4,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                SpecialRoleImage(
                                  role: SpecialRole.mrMeme,
                                  size: 44,
                                  animated: true,
                                  pulse: true,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'مستر ميم الجولة هذي: ${game.mrMemePlayer!.name} — لازم يوصف كلمتو بالإشارات فقط!',
                                    style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (game.activeGhosts.isNotEmpty)
                    FadeSlideIn(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          color: SpecialRole.ghost.color.withValues(alpha: p.isDark ? 0.22 : 0.10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: SpecialRole.ghost.color,
                              width: 1.4,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                SpecialRoleImage(
                                  role: SpecialRole.ghost,
                                  size: 44,
                                  animated: true,
                                  glow: true,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'الشبح: ${game.activeGhosts.map((g) => g.name).join("، ")} — ينجم يشارك في النقاش ويصوّت!',
                                    style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (game.isFalafelPendingThisRound && game.falafelVendorPlayer != null)
                    FadeSlideIn(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          color: p.oliveSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: BorderSide(color: p.oliveText, width: 1.4),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    SpecialRoleImage(
                                      role: SpecialRole.falafelVendor,
                                      size: 44,
                                      animated: true,
                                      pulse: true,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'بيّاع الفلافل (${game.falafelVendorPlayer!.name}) — اختار لاعب يعطيه فلافل:',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: p.ink,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final recipient in game.livingPlayers
                                        .where((pl) => pl.id != game.falafelVendorPlayer!.id))
                                      ActionChip(
                                        avatar: Icon(
                                          SpecialRole.falafelVendor.icon,
                                          size: 16,
                                          color: p.oliveText,
                                        ),
                                        label: Text(recipient.name),
                                        onPressed: () {
                                          state.giveFalafel(recipient.id);
                                          if (mounted) setState(() {});
                                        },
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                  else if (game.falafelTargetPlayer != null &&
                      game.falafelEffectThisRound != null)
                    FadeSlideIn(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Card(
                          color: game.falafelEffectThisRound ==
                                  FalafelEffect.protection
                              ? p.oliveSoft
                              : p.terracottaSoft,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: game.falafelEffectThisRound ==
                                      FalafelEffect.protection
                                  ? p.oliveText
                                  : p.terracottaText,
                              width: 1.4,
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              children: [
                                Icon(
                                  game.falafelEffectThisRound ==
                                          FalafelEffect.protection
                                      ? Icons.shield_rounded
                                      : Icons.local_fire_department_rounded,
                                  color: game.falafelEffectThisRound ==
                                          FalafelEffect.protection
                                      ? p.oliveText
                                      : p.terracottaText,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    game.falafelEffectThisRound ==
                                            FalafelEffect.protection
                                        ? 'فلافل محمية: ${game.falafelTargetPlayer!.name} محمي من الخروج الجولة هذي!'
                                        : 'فلافل مخربة: ${game.falafelTargetPlayer!.name} (-1 نقطة لو خرج الجولة هذي).',
                                    style: TextStyle(
                                      color: p.ink,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Optional interactive discussion timer.
                  FadeSlideIn(
                    delayMs: 40,
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            TimerDial(
                              remainingSeconds: _remainingSeconds,
                              totalSeconds: _selectedPresetSeconds,
                              running: _timerRunning,
                              lowTime: isLowTime,
                              label: _formatClock(_remainingSeconds),
                              size: 82,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    for (final preset in [30, 60, 90, 120, 180])
                                      Padding(
                                        padding: const EdgeInsets.only(left: 4),
                                        child: ChoiceChip(
                                          selected: _selectedPresetSeconds == preset,
                                          label: Text('${preset}ث'),
                                          onSelected: (_) => _selectPreset(preset),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            IconButton.filledTonal(
                              tooltip: 'إعادة ضبط الوقت',
                              onPressed: _resetTimer,
                              icon: const Icon(Icons.replay_rounded),
                            ),
                            const SizedBox(width: 4),
                            IconButton.filled(
                              tooltip: _timerRunning ? 'إيقاف مؤقت' : 'ابدأ الوقت',
                              onPressed: _toggleTimer,
                              style: IconButton.styleFrom(
                                backgroundColor: _timerRunning
                                    ? AppColors.terracotta
                                    : AppColors.sidiBlue,
                                foregroundColor: Colors.white,
                              ),
                              icon: Icon(
                                _timerRunning
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'ترتيب الكلام ($spokenCount/${speakingOrder.length})',
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: p.heading,
                              ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'خلّط ترتيب الكلام',
                        onPressed: _shuffleSpeakerOrder,
                        icon: Icon(
                          Icons.shuffle_rounded,
                          color: p.accentBlue,
                          size: 20,
                        ),
                      ),
                      IconButton(
                        tooltip: 'إعادة العلامات',
                        onPressed: _spokenPlayerIds.isNotEmpty
                            ? _resetSpokenChecks
                            : null,
                        icon: Icon(
                          Icons.refresh_rounded,
                          color: p.mutedInk,
                          size: 20,
                        ),
                      ),
                      AccentBadge(
                        label: '${game.livingOutsidersCount} دخلاء مازالوا',
                        backgroundColor: p.tile,
                        foregroundColor: p.heading,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'انزل على اسم أي لاعب باش تعلّم إنّو عطى تلميحه.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: p.mutedInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: speakingOrder.isEmpty
                          ? 0
                          : spokenCount / speakingOrder.length,
                      minHeight: 7,
                      backgroundColor: p.tile,
                      valueColor: AlwaysStoppedAnimation<Color>(p.oliveText),
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < speakingOrder.length; i++) ...[
                    FadeSlideIn(
                      delayMs: (i * 35).clamp(0, 220),
                      child: BouncyTap(
                        onTap: () => _togglePlayerSpoken(speakingOrder[i].id),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerRight,
                              end: Alignment.centerLeft,
                              colors: _spokenPlayerIds.contains(speakingOrder[i].id)
                                  ? [
                                      p.oliveSoft,
                                      p.oliveSoft.withValues(alpha: 0.55),
                                    ]
                                  : [
                                      p.surface,
                                      i == 0
                                          ? AppColors.saffron
                                              .withValues(alpha: 0.12)
                                          : p.surface,
                                    ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: _spokenPlayerIds.contains(speakingOrder[i].id)
                                  ? p.oliveText
                                  : (i == 0
                                      ? AppColors.saffron
                                      : p.border),
                              width: _spokenPlayerIds.contains(speakingOrder[i].id)
                                  ? 1.8
                                  : (i == 0 ? 1.6 : 1.2),
                            ),
                            boxShadow: [
                              ...p.shadow(blur: 10, y: 4),
                              if (i == 0 &&
                                  !_spokenPlayerIds
                                      .contains(speakingOrder[i].id))
                                BoxShadow(
                                  color: AppColors.saffron
                                      .withValues(alpha: 0.22),
                                  blurRadius: 16,
                                  spreadRadius: -3,
                                ),
                            ],
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: _spokenPlayerIds.contains(speakingOrder[i].id)
                                        ? AppColors.olive
                                        : (i == 0 ? AppColors.saffron : p.tile),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: _spokenPlayerIds.contains(speakingOrder[i].id)
                                      ? const Icon(
                                          Icons.check_rounded,
                                          size: 18,
                                          color: Colors.white,
                                        )
                                      : Text(
                                          '${i + 1}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w900,
                                            color: i == 0
                                                ? AppColors.ink
                                                : p.heading,
                                          ),
                                        ),
                                ),
                                const SizedBox(width: 12),
                                PlayerAvatar(
                                  name: speakingOrder[i].name,
                                  colorIndex: state.avatarColorIndexFor(speakingOrder[i]),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        speakingOrder[i].name,
                                        style: TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          color: p.ink,
                                        ),
                                      ),
                                      if (game.hasPlayerPeekedWord(speakingOrder[i].id))
                                        Text(
                                          'عاود شاف كلمتو (${game.wordPeekCountFor(speakingOrder[i].id)}×)',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color: p.saffronText,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (game.mrMemePlayer?.id == speakingOrder[i].id) ...[
                                  SpecialRoleBadgeImage(
                                    role: SpecialRole.mrMeme,
                                    labelOverride: 'إشارات فقط',
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                if (game.hasPlayerPeekedWord(speakingOrder[i].id)) ...[
                                  Icon(
                                    Icons.visibility_rounded,
                                    size: 18,
                                    color: p.saffronText,
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                if (i == 0 &&
                                    !_spokenPlayerIds.contains(speakingOrder[i].id))
                                  AccentBadge(
                                    label: 'يبدا هو',
                                    backgroundColor: p.saffronSoft,
                                    foregroundColor: p.saffronText,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 12),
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
                    label: 'مرّ للتصويت',
                    icon: Icons.how_to_vote_rounded,
                    gradient: AppColors.goldGradient,
                    foregroundColor: AppColors.ink,
                    shadowColor: AppColors.saffronDeep,
                    minHeight: 58,
                    onPressed: () {
                      unawaited(GameAudio.instance.play(GameSfx.whoosh));
                      _timer?.cancel();
                      state.startVoting();
                      Navigator.of(context).pushReplacement(
                        gameRoute(VoteScreen(state: state)),
                      );
                    },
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
