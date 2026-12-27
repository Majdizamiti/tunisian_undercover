import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Dramatic full-screen card-dealing transition shown right after roles are
/// assigned and just before the pass-the-phone reveal screen opens.
Future<void> showDealSplash(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'توزيع الأدوار',
    barrierColor: const Color(0xF2070418),
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, animation, secondaryAnimation) =>
        const _DealSplash(),
  );
}

class _DealSplash extends StatefulWidget {
  const _DealSplash();

  @override
  State<_DealSplash> createState() => _DealSplashState();
}

class _DealSplashState extends State<_DealSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          final navigator = Navigator.of(context);
          if (navigator.canPop()) navigator.pop();
        }
      });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Material(
        color: Colors.transparent,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                Color(0xFF07041A),
                Color(0xFF17104E),
                Color(0xFF3A1D7A),
              ],
            ),
          ),
          child: SafeArea(
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = Curves.easeOutCubic.transform(_controller.value);
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 270,
                        height: 230,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            for (var i = 0; i < 5; i++)
                              _FanCard(
                                index: i,
                                progress: t,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Opacity(
                        opacity: (t * 2.2).clamp(0.0, 1.0),
                        child: const Text(
                          'جاري توزيع الأدوار...',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 27,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Opacity(
                        opacity: (t * 2.2 - 0.5).clamp(0.0, 1.0),
                        child: const Text(
                          'خبّي عينيك! كل لاعب باش يشوف بطاقتو بالسر',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFFC9BDF5),
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const _DealDots(),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FanCard extends StatelessWidget {
  const _FanCard({required this.index, required this.progress});

  final int index;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final start = index * 0.08;
    final local = ((progress - start) / (1.0 - start)).clamp(0.0, 1.0);
    final eased = Curves.easeOutBack.transform(local);
    final angle = (index - 2) * 0.16 * (1.0 - eased * 0.72);
    final dx = (index - 2) * 34.0 * eased;
    final dy = (index == 2 ? -18.0 : (index % 2 == 0 ? 10.0 : 0.0)) * eased;
    final scale = 0.55 + 0.45 * eased;
    final accent = switch (index % 3) {
      0 => AppColors.saffron,
      1 => AppColors.terracotta,
      _ => AppColors.azure,
    };

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.rotate(
        angle: angle,
        child: Transform.scale(
          scale: scale,
          child: Container(
            width: 118,
            height: 168,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2A2068), Color(0xFF120D30)],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(42),
                bottom: Radius.circular(16),
              ),
              border: Border.all(color: accent, width: 2),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.10),
                  border: Border.all(
                    color: accent.withValues(alpha: 0.85),
                    width: 2,
                  ),
                ),
                child: Icon(
                  Icons.question_mark_rounded,
                  color: accent,
                  size: 28,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DealDots extends StatefulWidget {
  const _DealDots();

  @override
  State<_DealDots> createState() => _DealDotsState();
}

class _DealDotsState extends State<_DealDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..repeat(reverse: true, count: 2);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Container(
                width: 9,
                height: 9,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.saffron.withValues(
                    alpha: 0.35 +
                        0.55 *
                            (0.5 +
                                0.5 *
                                    math.sin(
                                      (_controller.value + i * 0.22) *
                                          math.pi *
                                          2,
                                    )),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
