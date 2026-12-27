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
import 'result_screen.dart';

/// Final-chance guess screen shown when an eliminated player is Mr. White.
class MrWhiteGuessScreen extends StatefulWidget {
  const MrWhiteGuessScreen({super.key, required this.state});

  final AppState state;

  @override
  State<MrWhiteGuessScreen> createState() => _MrWhiteGuessScreenState();
}

class _MrWhiteGuessScreenState extends State<MrWhiteGuessScreen> {
  final TextEditingController _guessController = TextEditingController();
  String? _validationError;

  AppState get state => widget.state;

  @override
  void dispose() {
    _guessController.dispose();
    super.dispose();
  }

  void _submitGuess() {
    final text = _guessController.text.trim();
    if (text.isEmpty) {
      setState(() => _validationError = 'اكتب تخمينك أو اضغط على "تخطّى".');
      return;
    }

    unawaited(GameAudio.instance.play(GameSfx.sting));
    state.submitMrWhiteGuess(text);
    _routeNext();
  }

  void _skipGuess() {
    unawaited(GameAudio.instance.play(GameSfx.whoosh));
    state.skipMrWhiteGuess();
    _routeNext();
  }

  Future<void> _skipGuessWithConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد التخطي'),
        content: const Text('متأكد تحب تتخطى التخمين؟ باش تخسر الجولة لصالح المدنيين.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.terracotta,
            ),
            child: const Text('أكيد، تخطّى'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      _skipGuess();
    }
  }

  Future<void> _handleHomeButton() async {
    final quit = await confirmQuitGame(context);
    if (quit && mounted) {
      state.clearActiveGame();
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  void _routeNext() {
    final game = state.activeGame;
    if (game == null || !mounted) return;

    final Widget next = game.phase == GamePhase.finished
        ? ResultScreen(state: state)
        : DiscussionScreen(state: state);

    Navigator.of(context).pushReplacement(gameRoute(next));
  }

  @override
  Widget build(BuildContext context) {
    final game = state.activeGame;
    final mrWhite = game?.pendingMrWhitePlayer;
    if (game == null || mrWhite == null) {
      return const Scaffold(body: Center(child: Text('لا توجد جولة نشطة')));
    }

    final textTheme = Theme.of(context).textTheme;

    return GameScaffold(
      body: Column(
        children: [
          TileDotHeader(
            title: 'فرصة مستر وايت الأخيرة',
            subtitle: '${mrWhite.name} طلع هو مستر وايت!',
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
                    borderColor: AppColors.saffronDark,
                    accentColor: AppColors.saffron,
                    padding: const EdgeInsets.fromLTRB(22, 34, 22, 26),
                    child: Column(
                      children: [
                        SizedBox(
                          width: 190,
                          height: 132,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Starburst(
                                color: AppColors.saffron,
                                size: 186,
                                durationMs: 1000,
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  PopIn(
                                    durationMs: 520,
                                    child: PlayerAvatar(
                                      name: mrWhite.name,
                                      colorIndex:
                                          state.avatarColorIndexFor(mrWhite),
                                      size: 58,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  PopIn(
                                    delayMs: 90,
                                    durationMs: 560,
                                    fromScale: 0.5,
                                    child: RoleImage(
                                      role: Role.mrWhite,
                                      size: 58,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'تخمّن كلمة المدنيين؟',
                          textAlign: TextAlign.center,
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: context.sidi.heading,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'لو تخمينك صحيح، تربح الجولة فوراً! اللعبة متسامحة '
                          'مع الهمزات، التاء المربوطة، والـ"ال".',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: context.sidi.mutedInk,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  TextField(
                    controller: _guessController,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submitGuess(),
                    decoration: InputDecoration(
                      labelText: 'اكتب الكلمة السرية للمدنيين',
                      hintText: 'مثال: كسكسي',
                      errorText: _validationError,
                      prefixIcon: const Icon(Icons.edit_outlined),
                      suffixIcon: _guessController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () =>
                                  setState(() => _guessController.clear()),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 18),
                  GradientActionButton(
                    onPressed: _submitGuess,
                    icon: Icons.check_circle_outline,
                    label: 'أكّد التخمين',
                    gradient: AppColors.goldGradient,
                    foregroundColor: AppColors.ink,
                    shadowColor: AppColors.saffronDeep,
                    minHeight: 58,
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _skipGuessWithConfirmation,
                    child: const Text('ما نعرفش / تخطّى'),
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
