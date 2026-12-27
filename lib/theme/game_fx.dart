import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Full-screen animated Sidi Bou Said backdrop: drifting aurora glows plus a
/// subtle zellige star field. Animation is a bounded, seamless 9s drift so it
/// stays smooth and test-friendly (no perpetual ticker).
class GameBackdrop extends StatefulWidget {
  const GameBackdrop({super.key});

  @override
  State<GameBackdrop> createState() => _GameBackdropState();
}

class _GameBackdropState extends State<GameBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 9000),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _BackdropPainter(
                progress: _controller.value,
                isDark: p.isDark,
                wall: p.wall,
                accent: p.accentBlue,
                gold: AppColors.saffron,
                warm: p.terracottaText,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter({
    required this.progress,
    required this.isDark,
    required this.wall,
    required this.accent,
    required this.gold,
    required this.warm,
  });

  final double progress;
  final bool isDark;
  final Color wall;
  final Color accent;
  final Color gold;
  final Color warm;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final base = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color.lerp(wall, Colors.black, 0.28)!,
        wall,
        Color.lerp(wall, accent, isDark ? 0.07 : 0.11)!,
      ],
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = base);

    final wave = progress * math.pi * 2;
    final w = size.width;
    final h = size.height;

    _blob(
      canvas,
      Offset(w * (0.16 + 0.06 * math.sin(wave)), h * (0.14 + 0.05 * math.cos(wave))),
      w * 0.76,
      accent.withValues(alpha: isDark ? 0.30 : 0.27),
    );
    _blob(
      canvas,
      Offset(w * (0.90 + 0.05 * math.cos(wave + 1.2)), h * (0.36 + 0.06 * math.sin(wave + 0.6))),
      w * 0.68,
      gold.withValues(alpha: isDark ? 0.16 : 0.20),
    );
    _blob(
      canvas,
      Offset(w * (0.52 + 0.07 * math.sin(wave + 2.4)), h * (0.90 + 0.04 * math.cos(wave + 1.8))),
      w * 0.80,
      warm.withValues(alpha: isDark ? 0.22 : 0.18),
    );
    _blob(
      canvas,
      Offset(w * (0.82 + 0.05 * math.sin(wave + 4.1)), h * (0.78 + 0.05 * math.cos(wave + 3.2))),
      w * 0.55,
      const Color(0xFF7B3BFF).withValues(alpha: isDark ? 0.22 : 0.18),
    );

    // Subtle zellige star field with twinkling gold studs.
    final starPaint = Paint()
      ..color = Colors.white.withValues(alpha: isDark ? 0.075 : 0.09)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const step = 58.0;
    final drift = progress * 14.0;
    for (var row = -1; row * step < h + step; row++) {
      for (var col = -1; col * step < w + step; col++) {
        final cx = col * step + (row.isOdd ? step / 2 : 0) + drift;
        final cy = row * step + math.sin(wave + row * 0.7 + col * 0.4) * 4.0;
        final isStar = (row + col).isEven;
        if (isStar) {
          _diamond(canvas, Offset(cx, cy), 9.0, starPaint);
          _diamond(canvas, Offset(cx, cy), 4.5, starPaint);
          final twinkle = 0.5 + 0.5 * math.sin(wave * 2 + row * 1.3 + col * 0.9);
          canvas.drawCircle(
            Offset(cx, cy),
            1.5 + twinkle * 0.9,
            Paint()
              ..color = gold.withValues(alpha: 0.10 + twinkle * 0.26),
          );
        } else {
          canvas.drawCircle(Offset(cx, cy), 1.6, starPaint);
        }
      }
    }

    // Cinematic vignette to focus attention on the cards.
    final vignette = RadialGradient(
      radius: 0.95,
      colors: [
        Colors.transparent,
        Colors.black.withValues(alpha: isDark ? 0.52 : 0.42),
      ],
      stops: const [0.55, 1.0],
    ).createShader(rect);
    canvas.drawRect(rect, Paint()..shader = vignette);
  }

  void _blob(Canvas canvas, Offset center, double radius, Color color) {
    final shader = RadialGradient(
      colors: [color, color.withValues(alpha: 0)],
    ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, Paint()..shader = shader);
  }

  void _diamond(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius, center.dy)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isDark != isDark ||
      oldDelegate.wall != wall;
}

/// Scaffold wrapper that paints the animated [GameBackdrop] behind [body]
/// while keeping the standard themed scaffold background intact.
class GameScaffold extends StatelessWidget {
  const GameScaffold({
    super.key,
    required this.body,
    this.resizeToAvoidBottomInset = true,
  });

  final Widget body;
  final bool resizeToAvoidBottomInset;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const GameBackdrop(),
          body,
        ],
      ),
    );
  }
}

/// Shows the 4-stage party loop as a glowing glass ribbon inside dark headers.
class PhaseRibbon extends StatelessWidget {
  const PhaseRibbon({
    super.key,
    required this.activeIndex,
    this.compact = false,
  });

  /// 0 = reveal, 1 = discussion, 2 = vote, 3 = result.
  final int activeIndex;
  final bool compact;

  static const List<String> _labels = ['اكشف', 'ناقش', 'صوّت', 'النتيجة'];
  static const List<IconData> _icons = [
    Icons.style_rounded,
    Icons.forum_rounded,
    Icons.how_to_vote_rounded,
    Icons.emoji_events_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'المرحلة ${activeIndex + 1} من 4: ${_labels[activeIndex.clamp(0, 3)]}',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < _labels.length; i++) ...[
            if (i > 0)
              Container(
                width: compact ? 12 : 20,
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                color: i <= activeIndex
                    ? AppColors.saffron
                    : Colors.white.withValues(alpha: 0.22),
              ),
            _PhasePill(
              label: _labels[i],
              icon: _icons[i],
              active: i == activeIndex,
              done: i < activeIndex,
              compact: compact,
            ),
          ],
        ],
      ),
    );
  }
}

class _PhasePill extends StatelessWidget {
  const _PhasePill({
    required this.label,
    required this.icon,
    required this.active,
    required this.done,
    required this.compact,
  });

  final String label;
  final IconData icon;
  final bool active;
  final bool done;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: active ? 0.86 : 1.0, end: 1.0),
      duration: const Duration(milliseconds: 420),
      curve: Curves.elasticOut,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 10,
          vertical: compact ? 5 : 6,
        ),
        decoration: BoxDecoration(
          gradient: active ? AppColors.goldGradient : null,
          color: active
              ? null
              : Colors.white.withValues(alpha: done ? 0.22 : 0.10),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: active
                ? Colors.white.withValues(alpha: 0.7)
                : Colors.white.withValues(alpha: done ? 0.35 : 0.16),
            width: 1.2,
          ),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: AppColors.saffron.withValues(alpha: 0.55),
                    blurRadius: 14,
                    spreadRadius: 0.5,
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              done ? Icons.check_rounded : icon,
              size: compact ? 13 : 15,
              color: active ? AppColors.ink : Colors.white,
            ),
            if (active) ...[
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w900,
                  fontSize: compact ? 11 : 12.5,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Elastic pop-in entrance for cards, avatars and banners.
class PopIn extends StatelessWidget {
  const PopIn({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 520,
    this.fromScale = 0.72,
  });

  final Widget child;
  final int delayMs;
  final int durationMs;
  final double fromScale;

  @override
  Widget build(BuildContext context) {
    final total = delayMs + durationMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: total),
      builder: (context, raw, child) {
        final start = delayMs / total;
        final linear =
            ((raw - start) / (1.0 - start)).clamp(0.0, 1.0);
        final curved = Curves.elasticOut.transform(linear);
        final opacity = Curves.easeOut.transform(
          (linear * 2.4).clamp(0.0, 1.0),
        );
        return Opacity(
          opacity: opacity,
          child: Transform.scale(
            scale: fromScale + (1.0 - fromScale) * curved,
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Animated count-up number for stats and scores.
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({
    super.key,
    required this.value,
    this.durationMs = 700,
    this.delayMs = 0,
    this.style,
    this.prefix = '',
    this.suffix = '',
  });

  final int value;
  final int durationMs;
  final int delayMs;
  final TextStyle? style;
  final String prefix;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final total = delayMs + durationMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: total),
      curve: Curves.easeOutCubic,
      builder: (context, raw, _) {
        final start = delayMs / total;
        final t = ((raw - start) / (1.0 - start)).clamp(0.0, 1.0);
        final current = (value * t).round();
        return Text('$prefix$current$suffix', style: style);
      },
    );
  }
}

/// Expanding starburst rays used behind newly revealed secret cards.
class Starburst extends StatefulWidget {
  const Starburst({
    super.key,
    required this.color,
    this.size = 220,
    this.durationMs = 760,
  });

  final Color color;
  final double size;
  final int durationMs;

  @override
  State<Starburst> createState() => _StarburstState();
}

class _StarburstState extends State<Starburst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.durationMs),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          size: Size.square(widget.size),
          painter: _StarburstPainter(
            progress: _controller.value,
            color: widget.color,
          ),
        ),
      ),
    );
  }
}

class _StarburstPainter extends CustomPainter {
  const _StarburstPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = Offset(size.width / 2, size.height / 2);
    final eased = Curves.easeOutCubic.transform(progress);
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    const rays = 14;

    final rayPaint = Paint()
      ..color = color.withValues(alpha: 0.55 * fade)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < rays; i++) {
      final angle = (i / rays) * math.pi * 2 + progress * 0.5;
      final inner = size.width * (0.16 + eased * 0.22);
      final outer = size.width * (0.28 + eased * 0.22);
      canvas.drawLine(
        center + Offset(math.cos(angle), math.sin(angle)) * inner,
        center + Offset(math.cos(angle), math.sin(angle)) * outer,
        rayPaint,
      );
    }

    final ringPaint = Paint()
      ..color = color.withValues(alpha: 0.38 * fade)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawCircle(center, size.width * (0.20 + eased * 0.28), ringPaint);

    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.85 * fade);
    for (var i = 0; i < 8; i++) {
      final angle = (i / 8) * math.pi * 2 + 0.4;
      final dist = size.width * (0.24 + eased * 0.24);
      canvas.drawCircle(
        center + Offset(math.cos(angle), math.sin(angle)) * dist,
        2.2 * (1.0 - progress * 0.5),
        dotPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarburstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

/// Circular countdown dial with a gradient arc, heart-beat pulse when low.
class TimerDial extends StatelessWidget {
  const TimerDial({
    super.key,
    required this.remainingSeconds,
    required this.totalSeconds,
    required this.running,
    required this.lowTime,
    required this.label,
    this.size = 132,
  });

  final int remainingSeconds;
  final int totalSeconds;
  final bool running;
  final bool lowTime;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final progress = totalSeconds <= 0
        ? 0.0
        : (remainingSeconds / totalSeconds).clamp(0.0, 1.0);
    final accent = lowTime
        ? p.terracottaText
        : running
            ? AppColors.saffron
            : p.accentBlue;

    return Semantics(
      label: '$label: $remainingSeconds ثانية',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: progress),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        builder: (context, animatedProgress, _) {
          return AnimatedScale(
            scale: lowTime && running ? 1.035 : 1.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutBack,
            child: SizedBox(
              width: size,
              height: size,
              child: CustomPaint(
                painter: _TimerDialPainter(
                  progress: animatedProgress,
                  accent: accent,
                  track: p.tile,
                  fill: p.surface,
                  lowTime: lowTime,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: size * 0.205,
                          fontWeight: FontWeight.w900,
                          color: lowTime ? p.terracottaText : p.heading,
                          height: 1.05,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            running
                                ? Icons.graphic_eq_rounded
                                : Icons.hourglass_bottom_rounded,
                            size: size * 0.12,
                            color: accent,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            running ? 'يشتغل' : 'واقف',
                            style: TextStyle(
                              fontSize: size * 0.085,
                              fontWeight: FontWeight.w800,
                              color: p.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TimerDialPainter extends CustomPainter {
  const _TimerDialPainter({
    required this.progress,
    required this.accent,
    required this.track,
    required this.fill,
    required this.lowTime,
  });

  final double progress;
  final Color accent;
  final Color track;
  final Color fill;
  final bool lowTime;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = fill
        ..style = PaintingStyle.fill,
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = track
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11,
    );

    final sweep = 2 * math.pi * progress;
    final shader = SweepGradient(
      startAngle: 0,
      endAngle: math.pi * 2,
      colors: lowTime
          ? [AppColors.coral, AppColors.terracotta, AppColors.coral]
          : [AppColors.saffron, AppColors.azure, AppColors.saffron],
      transform: const GradientRotation(-math.pi / 2),
    ).createShader(rect);

    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round,
    );

    final headAngle = -math.pi / 2 + sweep;
    final head = center + Offset(math.cos(headAngle), math.sin(headAngle)) * radius;
    canvas.drawCircle(
      head,
      7.5,
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
    canvas.drawCircle(
      head,
      5.2,
      Paint()..color = accent,
    );
  }

  @override
  bool shouldRepaint(covariant _TimerDialPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.lowTime != lowTime ||
      oldDelegate.accent != accent;
}

/// One-shot diagonal light sheen swept across primary CTA buttons.
class SheenSweep extends StatefulWidget {
  const SheenSweep({
    super.key,
    required this.child,
    this.delayMs = 260,
    this.durationMs = 900,
  });

  final Widget child;
  final int delayMs;
  final int durationMs;

  @override
  State<SheenSweep> createState() => _SheenSweepState();
}

class _SheenSweepState extends State<SheenSweep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: widget.durationMs),
    );
    _delayTimer = Timer(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _controller.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Stack(
          fit: StackFit.passthrough,
          children: [
            child!,
            if (_controller.value > 0 && _controller.value < 1)
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: CustomPaint(
                      painter: _SheenPainter(progress: _controller.value),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
      child: widget.child,
    );
  }
}

class _SheenPainter extends CustomPainter {
  const _SheenPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeInOutCubic.transform(progress);
    final x = -size.width * 0.4 + eased * size.width * 1.8;
    final band = Path()
      ..moveTo(x, 0)
      ..lineTo(x + size.width * 0.22, 0)
      ..lineTo(x + size.width * 0.06, size.height)
      ..lineTo(x - size.width * 0.16, size.height)
      ..close();
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: 0.45),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(x - size.width * 0.2, 0, size.width * 0.45, size.height));
    canvas.drawPath(band, paint);
  }

  @override
  bool shouldRepaint(covariant _SheenPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Small animated "live" equalizer used beside active status labels.
class WaveDots extends StatefulWidget {
  const WaveDots({super.key, required this.color, this.size = 18});

  final Color color;
  final double size;

  @override
  State<WaveDots> createState() => _WaveDotsState();
}

class _WaveDotsState extends State<WaveDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true, count: 4);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: 3.2,
                  height: widget.size * (0.35 + 0.55 * math.sin((t + i * 0.24) * math.pi).abs()),
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
