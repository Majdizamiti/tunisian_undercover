import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/game_audio.dart';
import '../theme/app_colors.dart';
import '../theme/game_fx.dart';
import '../theme/sidi_bou_widgets.dart';

/// Age confirmation and explicit opt-in screen for "+18" adult-theme packs.
class AdultAgeGateScreen extends StatefulWidget {
  const AdultAgeGateScreen({super.key});

  static Future<bool> show(BuildContext context) async {
    final result = await Navigator.of(context).push<bool>(
      gameRoute(const AdultAgeGateScreen()),
    );
    return result == true;
  }

  @override
  State<AdultAgeGateScreen> createState() => _AdultAgeGateScreenState();
}

class _AdultAgeGateScreenState extends State<AdultAgeGateScreen> {
  bool _ageConfirmed = false;
  bool _explicitOptIn = false;

  bool get _canActivate => _ageConfirmed && _explicitOptIn;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return GameScaffold(
      body: Column(
        children: [
          TileDotHeader(
            title: 'محتوى الكبار (+18)',
            subtitle: 'تأكيد العمر والموافقة الصريحة قبل التفعيل',
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF4A1812), AppColors.terracotta, AppColors.coral],
            ),
            leading: IconButton(
              tooltip: 'رجوع',
              onPressed: () {
                unawaited(GameAudio.instance.play(GameSfx.tap));
                Navigator.of(context).pop(false);
              },
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FadeSlideIn(
                    child: ArchedSecretCard(
                      borderColor: AppColors.terracotta,
                      accentColor: AppColors.saffron,
                      padding: const EdgeInsets.fromLTRB(20, 34, 20, 24),
                      child: Column(
                        children: [
                          SizedBox(
                            width: 150,
                            height: 116,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Starburst(
                                  color: AppColors.saffron,
                                  size: 160,
                                  durationMs: 1000,
                                ),
                                Container(
                                  width: 72,
                                  height: 72,
                                  decoration: const BoxDecoration(
                                    gradient: AppColors.dangerGradient,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Color(0x66FF6B57),
                                        blurRadius: 18,
                                        offset: Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.shield_rounded,
                                    color: Colors.white,
                                    size: 36,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'حزم مواضيع الكبار',
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: context.sidi.heading,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'الوضع "+18" يكون مغلق تلقائياً. الكلمات تدور حول مواضيع '
                            'الحياة اليومية للكبار فقط: السهريات، العلاقات والارتباط، '
                            'ومواقف المسؤولية. ما فيها حتى محتوى جنسي أو كلام بذيء.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: context.sidi.mutedInk,
                              height: 1.55,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              AccentBadge(
                                label: 'السهريات والخروجات',
                                icon: Icons.nightlife_rounded,
                              ),
                              AccentBadge(
                                label: 'العلاقات والارتباط',
                                icon: Icons.favorite_rounded,
                              ),
                              AccentBadge(
                                label: 'مواقف الكبار',
                                icon: Icons.psychology_rounded,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FadeSlideIn(
                    delayMs: 80,
                    child: Card(
                      child: Column(
                        children: [
                          CheckboxListTile(
                            value: _ageConfirmed,
                            onChanged: (v) {
                              unawaited(GameAudio.instance.play(GameSfx.tap));
                              setState(() => _ageConfirmed = v ?? false);
                            },
                            activeColor: AppColors.terracotta,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            title: const Text(
                              'أؤكد أن عمري 18 سنة أو أكثر',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: const Text(
                              'مطلوب للوصول إلى حزم المواضيع الخاصة بالكبار',
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                          const Divider(height: 1),
                          CheckboxListTile(
                            value: _explicitOptIn,
                            onChanged: (v) {
                              unawaited(GameAudio.instance.play(GameSfx.tap));
                              setState(() => _explicitOptIn = v ?? false);
                            },
                            activeColor: AppColors.terracotta,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            title: const Text(
                              'أرغب في تفعيل وضع "+18" اختيارياً',
                              style: TextStyle(fontWeight: FontWeight.w800),
                            ),
                            subtitle: const Text(
                              'تنجم ترجع للوضع البسيط في أي وقت',
                            ),
                            controlAffinity: ListTileControlAffinity.leading,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  FadeSlideIn(
                    delayMs: 140,
                    child: FilledButton.icon(
                      onPressed: _canActivate
                          ? () {
                              unawaited(
                                GameAudio.instance.play(GameSfx.sparkle),
                              );
                              Navigator.of(context).pop(true);
                            }
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.terracotta,
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 58),
                        elevation: 4,
                        shadowColor: AppColors.terracotta,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_rounded),
                      label: const Text('تفعيل وضع +18'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () {
                      unawaited(GameAudio.instance.play(GameSfx.tap));
                      Navigator.of(context).pop(false);
                    },
                    child: const Text('الرجوع للوضع البسيط'),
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
