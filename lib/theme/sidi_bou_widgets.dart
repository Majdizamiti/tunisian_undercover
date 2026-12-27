import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/game_audio.dart';
import 'app_colors.dart';
import 'game_fx.dart';

/// Triggers identical tactile and audio feedback regardless of player role
/// so nobody listening or watching can infer a player's secret identity.
Future<void> triggerRoleNeutralFeedback() async {
  await HapticFeedback.lightImpact();
  await GameAudio.instance.play(GameSfx.tap);
}

/// Smooth party-game route transition with a playful zoom, slide and fade.
Route<T> gameRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      final fade = CurvedAnimation(
        parent: animation,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
        reverseCurve: Curves.easeIn,
      );
      return FadeTransition(
        opacity: fade,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.055),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          ),
        ),
      );
    },
  );
}

/// Returns a distinct icon representing each built-in Tunisian word pack.
IconData packIconForId(String packId) {
  return switch (packId) {
    'food' => Icons.restaurant_rounded,
    'household' => Icons.chair_rounded,
    'places' => Icons.location_city_rounded,
    'animals_nature' => Icons.eco_rounded,
    'jobs' => Icons.badge_rounded,
    'school_work' => Icons.school_rounded,
    'culture' => Icons.account_balance_rounded,
    'sports' => Icons.sports_soccer_rounded,
    'nightlife' => Icons.nightlife_rounded,
    'relationships' => Icons.favorite_rounded,
    'adult_dilemmas' => Icons.psychology_rounded,
    'custom_words' => Icons.auto_awesome_rounded,
    _ => Icons.style_rounded,
  };
}

/// Finite entrance animation (safe with `pumpAndSettle`).
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.durationMs = 360,
    this.offsetY = 16,
  });

  final Widget child;
  final int delayMs;
  final int durationMs;
  final double offsetY;

  @override
  Widget build(BuildContext context) {
    final total = delayMs + durationMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: total),
      curve: Curves.easeOutCubic,
      builder: (context, raw, child) {
        final start = delayMs / total;
        final t = raw <= start ? 0.0 : ((raw - start) / (1.0 - start)).clamp(0.0, 1.0);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * offsetY),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

/// Tactile bouncy wrapper giving buttons and cards a satisfying game-like press.
class BouncyTap extends StatefulWidget {
  const BouncyTap({
    super.key,
    required this.child,
    this.onTap,
    this.scaleDown = 0.96,
    this.haptic = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDown;
  final bool haptic;

  @override
  State<BouncyTap> createState() => _BouncyTapState();
}

class _BouncyTapState extends State<BouncyTap> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onTap == null) return;
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: widget.onTap == null
          ? null
          : () {
              if (widget.haptic) {
                HapticFeedback.selectionClick();
                unawaited(GameAudio.instance.play(GameSfx.tap));
              }
              widget.onTap!();
            },
      child: AnimatedScale(
        scale: _pressed ? widget.scaleDown : 1.0,
        duration: Duration(milliseconds: _pressed ? 90 : 160),
        curve: _pressed ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

/// Displays a confirmation dialog before exiting an active game round.
Future<bool> confirmQuitGame(BuildContext context) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: AppColors.terracotta),
          SizedBox(width: 8),
          Text('خروج من الجولة'),
        ],
      ),
      content: const Text(
        'متأكد تحب تخرج من الجولة الحالية؟ التقدم متاع الجولة مش باش يتحفظ.',
        style: TextStyle(fontSize: 15.5, height: 1.4),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('واصل اللعب'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.terracotta,
          ),
          child: const Text('أكيد، اخرج'),
        ),
      ],
    ),
  );
  return result == true;
}

/// Rich gradient CTA button with tactile bounce and glowing shadow.
class GradientActionButton extends StatelessWidget {
  const GradientActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.gradient = AppColors.goldGradient,
    this.foregroundColor = AppColors.ink,
    this.shadowColor = AppColors.saffronDeep,
    this.minHeight = 56,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Gradient gradient;
  final Color foregroundColor;
  final Color shadowColor;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;

    return BouncyTap(
      onTap: onPressed,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 180),
        opacity: enabled ? 1.0 : 0.45,
        child: Semantics(
          button: true,
          enabled: enabled,
          label: label,
          child: SheenSweep(
            child: Container(
              constraints: BoxConstraints(minHeight: minHeight),
              decoration: BoxDecoration(
                gradient: gradient,
                borderRadius: BorderRadius.circular(20),
              boxShadow: enabled
                  ? [
                      BoxShadow(
                        color: shadowColor.withValues(alpha: 0.34),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                      BoxShadow(
                        color: Colors.white.withValues(alpha: 0.25),
                        blurRadius: 0,
                        offset: const Offset(0, -1),
                      ),
                    ]
                  : const [],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(icon, color: foregroundColor, size: 24),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: foregroundColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Decorative header echoing Sidi Bou Said blue doors and Tunisian zellige stars.
class TileDotHeader extends StatelessWidget {
  const TileDotHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.bottom,
    this.padding = const EdgeInsets.fromLTRB(18, 10, 18, 22),
    this.gradient,
    this.showGoldRim = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final Widget? bottom;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  final bool showGoldRim;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final resolvedGradient = gradient ?? context.sidi.heroGradient;

    return Container(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: (context.sidi.isDark ? Colors.black : AppColors.midnight)
                .withValues(alpha: context.sidi.isDark ? 0.42 : 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: resolvedGradient),
              ),
            ),
            const Positioned.fill(
              child: _HeaderAura(),
            ),
            const Positioned.fill(
              child: CustomPaint(painter: _ZelligePatternPainter()),
            ),
            if (showGoldRim)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 4,
                child: const DecoratedBox(
                  decoration: BoxDecoration(gradient: AppColors.goldGradient),
                ),
              ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        if (leading != null)
                          _GlassIconSlot(child: leading!)
                        else
                          const SizedBox(width: 48),
                        Expanded(
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 21,
                            ),
                          ),
                        ),
                        if (trailing != null)
                          _GlassIconSlot(child: trailing!)
                        else
                          const SizedBox(width: 48),
                      ],
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        subtitle!,
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFFDCEBFF),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (bottom != null) ...[
                      const SizedBox(height: 16),
                      bottom!,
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

class _GlassIconSlot extends StatelessWidget {
  const _GlassIconSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: child,
    );
  }
}

/// Bounded animated light orbs sweeping across the zellige header.
class _HeaderAura extends StatelessWidget {
  const _HeaderAura();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 5200),
      curve: Curves.easeInOut,
      builder: (context, t, _) {
        return CustomPaint(painter: _HeaderAuraPainter(progress: t));
      },
    );
  }
}

class _HeaderAuraPainter extends CustomPainter {
  const _HeaderAuraPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.saffron.withValues(alpha: 0.30),
          AppColors.saffron.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * (0.15 + progress * 0.2), size.height * 0.25),
        radius: size.width * 0.55,
      ));
    canvas.drawRect(Offset.zero & size, gold);

    final azure = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.24),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * (0.92 - progress * 0.18), size.height * 0.7),
        radius: size.width * 0.5,
      ));
    canvas.drawRect(Offset.zero & size, azure);

    final swirl = Paint()
      ..color = AppColors.saffron.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    final center = Offset(size.width / 2, size.height * 0.55);
    final radius = size.width * (0.28 + progress * 0.06);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      progress * 1.4,
      math.pi * 0.9,
      false,
      swirl,
    );
  }

  @override
  bool shouldRepaint(covariant _HeaderAuraPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Subtle Tunisian 8-point zellige star & door-stud geometric background painter.
class _ZelligePatternPainter extends CustomPainter {
  const _ZelligePatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final starStroke = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.10);
    final goldDotPaint = Paint()..color = AppColors.saffron.withValues(alpha: 0.18);

    const step = 44.0;
    for (var row = 0; row * step < size.height + step; row++) {
      for (var col = 0; col * step < size.width + step; col++) {
        final cx = col * step + (row.isOdd ? step / 2 : 0);
        final cy = row * step;
        final isStar = (row + col).isEven;

        if (isStar) {
          _drawDiamond(canvas, Offset(cx, cy), 12, starStroke);
          _drawDiamond(canvas, Offset(cx, cy), 6, starStroke);
          canvas.drawCircle(Offset(cx, cy), 2.1, goldDotPaint);
        } else {
          canvas.drawCircle(Offset(cx, cy), 1.8, dotPaint);
        }
      }
    }
  }

  void _drawDiamond(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..lineTo(center.dx + radius, center.dy)
      ..lineTo(center.dx, center.dy + radius)
      ..lineTo(center.dx - radius, center.dy)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Classic arched Sidi Bou Said doorway card with layered gold trim and studs.
class ArchedSecretCard extends StatelessWidget {
  const ArchedSecretCard({
    super.key,
    required this.child,
    this.backgroundColor,
    this.borderColor,
    this.accentColor = AppColors.saffron,
    this.padding = const EdgeInsets.fromLTRB(22, 36, 22, 26),
    this.showKeystone = true,
  });

  final Widget child;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color accentColor;
  final EdgeInsetsGeometry padding;
  final bool showKeystone;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final bg = backgroundColor ?? p.surface;
    final border = borderColor ?? p.accentBlue;
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(144),
          bottom: Radius.circular(30),
        ),
        border: Border.all(color: border, width: 2.6),
        boxShadow: [
          BoxShadow(
            color: border.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
          BoxShadow(
            color: accentColor.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(141),
          bottom: Radius.circular(27),
        ),
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(136),
                      bottom: Radius.circular(22),
                    ),
                    border: Border.all(
                      color: accentColor.withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                  ),
                ),
              ),
            ),
            if (showKeystone)
              Positioned(
                top: 14,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StudDot(color: accentColor.withValues(alpha: 0.7), size: 5),
                    const SizedBox(width: 8),
                    Container(
                      width: 42,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _StudDot(color: accentColor.withValues(alpha: 0.7), size: 5),
                  ],
                ),
              ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

class _StudDot extends StatelessWidget {
  const _StudDot({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

/// Colored circular avatar displaying a player's first grapheme/initial with glossy rim.
class PlayerAvatar extends StatelessWidget {
  const PlayerAvatar({
    super.key,
    required this.name,
    required this.colorIndex,
    this.size = 46,
    this.eliminated = false,
    this.highlighted = false,
  });

  final String name;
  final int colorIndex;
  final double size;
  final bool eliminated;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '؟' : trimmed.characters.first;
    final baseColor =
        eliminated ? const Color(0xFF93A1B3) : AppColors.avatarForIndex(colorIndex);
    final darker = HSLColor.fromColor(baseColor)
        .withLightness((HSLColor.fromColor(baseColor).lightness - 0.10).clamp(0.0, 1.0))
        .toColor();

    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: size,
        height: size,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [baseColor, darker],
          ),
          shape: BoxShape.circle,
          border: Border.all(
            color: highlighted ? AppColors.saffron : Colors.white,
            width: highlighted ? 3.2 : 2.4,
          ),
          boxShadow: [
            BoxShadow(
              color: (highlighted ? AppColors.saffronDeep : baseColor)
                  .withValues(alpha: highlighted ? 0.45 : 0.28),
              blurRadius: highlighted ? 16 : 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.44,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

/// Iconic Tunisian-inspired mask emblem displayed on the Home screen.
class MaskEmblem extends StatelessWidget {
  const MaskEmblem({super.key, this.size = 128});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'شعار لعبة الكلمة السرية',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.saffron.withValues(alpha: 0.34),
              blurRadius: 28,
              spreadRadius: 2,
            ),
            BoxShadow(
              color: AppColors.midnight.withValues(alpha: 0.26),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: CustomPaint(painter: const _MaskEmblemPainter()),
      ),
    );
  }
}

class _MaskEmblemPainter extends CustomPainter {
  const _MaskEmblemPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final center = Offset(w / 2, h / 2);

    // Whitewashed medallion with warm cream inner glow
    final bgShader = const RadialGradient(
      colors: [Colors.white, Color(0xFFEAF3FF)],
    ).createShader(Rect.fromCircle(center: center, radius: w * 0.49));
    canvas.drawCircle(center, w * 0.49, Paint()..shader = bgShader);

    // Double Tunisian saffron ring
    canvas.drawCircle(
      center,
      w * 0.44,
      Paint()
        ..color = AppColors.saffron
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.05,
    );
    canvas.drawCircle(
      center,
      w * 0.385,
      Paint()
        ..color = AppColors.deepBlue.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.015,
    );

    // 8 Sidi Bou Said door-studs around the ring
    for (var i = 0; i < 8; i++) {
      final angle = i * (math.pi / 4);
      final studCenter = Offset(
        center.dx + math.cos(angle) * w * 0.36,
        center.dy + math.sin(angle) * h * 0.36,
      );
      canvas.drawCircle(
        studCenter,
        i.isEven ? w * 0.025 : w * 0.015,
        Paint()..color = i.isEven ? AppColors.deepBlue : AppColors.saffronDeep,
      );
    }

    // Mystery mask silhouette with cobalt gradient
    final maskPath = Path()
      ..moveTo(w * 0.17, h * 0.43)
      ..quadraticBezierTo(w * 0.34, h * 0.27, w * 0.50, h * 0.35)
      ..quadraticBezierTo(w * 0.66, h * 0.27, w * 0.83, h * 0.43)
      ..quadraticBezierTo(w * 0.87, h * 0.65, w * 0.67, h * 0.70)
      ..quadraticBezierTo(w * 0.56, h * 0.71, w * 0.50, h * 0.60)
      ..quadraticBezierTo(w * 0.44, h * 0.71, w * 0.33, h * 0.70)
      ..quadraticBezierTo(w * 0.13, h * 0.65, w * 0.17, h * 0.43)
      ..close();

    final maskShader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [AppColors.azure, AppColors.sidiBlue, AppColors.deepBlue],
    ).createShader(Rect.fromLTWH(w * 0.15, h * 0.28, w * 0.70, h * 0.45));
    canvas.drawPath(maskPath, Paint()..shader = maskShader);

    // Mask gold trim highlight
    canvas.drawPath(
      maskPath,
      Paint()
        ..color = AppColors.saffron
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.018,
    );

    // Eye cutouts with subtle twinkle
    final eyePaint = Paint()..color = Colors.white;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.36, h * 0.51), width: w * 0.17, height: h * 0.10),
      eyePaint,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.64, h * 0.51), width: w * 0.17, height: h * 0.10),
      eyePaint,
    );
    final pupilPaint = Paint()..color = AppColors.midnight;
    canvas.drawCircle(Offset(w * 0.38, h * 0.51), w * 0.032, pupilPaint);
    canvas.drawCircle(Offset(w * 0.62, h * 0.51), w * 0.032, pupilPaint);
    canvas.drawCircle(Offset(w * 0.39, h * 0.50), w * 0.011, eyePaint);
    canvas.drawCircle(Offset(w * 0.63, h * 0.50), w * 0.011, eyePaint);

    // Decorative saffron forehead diamond
    final diamond = Path()
      ..moveTo(w * 0.50, h * 0.38)
      ..lineTo(w * 0.545, h * 0.445)
      ..lineTo(w * 0.50, h * 0.51)
      ..lineTo(w * 0.455, h * 0.445)
      ..close();
    canvas.drawPath(diamond, Paint()..color = AppColors.saffron);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Shared pill badge with crisp contrast and optional icon.
class AccentBadge extends StatelessWidget {
  const AccentBadge({
    super.key,
    required this.label,
    this.backgroundColor = AppColors.saffronSoft,
    this.foregroundColor = AppColors.saffronDark,
    this.icon,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: foregroundColor.withValues(alpha: 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: foregroundColor),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: foregroundColor,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Animated proportional bar visualizing Civil / Undercover / Mr. White balance.
class RoleBalanceBar extends StatelessWidget {
  const RoleBalanceBar({
    super.key,
    required this.civilCount,
    required this.undercoverCount,
    required this.mrWhiteCount,
  });

  final int civilCount;
  final int undercoverCount;
  final int mrWhiteCount;

  @override
  Widget build(BuildContext context) {
    final total = math.max(1, civilCount + undercoverCount + mrWhiteCount);

    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: 12,
        child: Row(
          children: [
            if (civilCount > 0)
              Expanded(
                flex: civilCount,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  color: AppColors.olive,
                ),
              ),
            if (undercoverCount > 0)
              Expanded(
                flex: undercoverCount,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  margin: const EdgeInsetsDirectional.only(start: 2),
                  color: AppColors.terracotta,
                ),
              ),
            if (mrWhiteCount > 0)
              Expanded(
                flex: mrWhiteCount,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  margin: const EdgeInsetsDirectional.only(start: 2),
                  color: AppColors.saffron,
                ),
              ),
            if (total == 0)
              const Expanded(child: ColoredBox(color: AppColors.skyTile)),
          ],
        ),
      ),
    );
  }
}

/// Accessible +/- stepper control with 48dp minimum touch targets.
class RoleStepperRow extends StatelessWidget {
  const RoleStepperRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.color,
    required this.onDecrement,
    required this.onIncrement,
  });

  final String title;
  final String subtitle;
  final int count;
  final Color color;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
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
                    fontWeight: FontWeight.w800,
                    fontSize: 15.5,
                    color: context.sidi.ink,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: context.sidi.mutedInk,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'نقص $title',
            onPressed: onDecrement,
            icon: const Icon(Icons.remove),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            transitionBuilder: (child, anim) =>
                ScaleTransition(scale: anim, child: child),
            child: SizedBox(
              key: ValueKey(count),
              width: 36,
              child: Text(
                '$count',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'زيد $title',
            onPressed: onIncrement,
            icon: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }
}

/// Simple / "+18" mode cards with glossy gradients, icon bubbles and glow.
class ContentModeSelector extends StatelessWidget {
  const ContentModeSelector({
    super.key,
    required this.isAdultSelected,
    required this.adultUnlocked,
    required this.onSelectSimple,
    required this.onSelectAdult,
  });

  final bool isAdultSelected;
  final bool adultUnlocked;
  final VoidCallback onSelectSimple;
  final VoidCallback onSelectAdult;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.border, width: 1.4),
        boxShadow: p.shadow(blur: 14, y: 5),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ModeTab(
              label: 'بسيط',
              subtitle: 'للعائلة والأصحاب',
              icon: Icons.family_restroom_rounded,
              selected: !isAdultSelected,
              locked: false,
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [AppColors.azure, AppColors.sidiBlue],
              ),
              shadowColor: AppColors.sidiBlue,
              onTap: onSelectSimple,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _ModeTab(
              label: adultUnlocked ? '+18 (مفعّل)' : '+18 (مقفول)',
              subtitle: adultUnlocked ? 'وضع جريء مفتوح' : 'يتطلب تأكيد السن',
              icon: adultUnlocked
                  ? Icons.verified_user_rounded
                  : Icons.lock_rounded,
              selected: isAdultSelected,
              locked: !adultUnlocked,
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [AppColors.coral, AppColors.terracotta, Color(0xFF8E1F12)],
              ),
              shadowColor: AppColors.terracotta,
              onTap: onSelectAdult,
            ),
          ),
        ],
      ),
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.locked,
    required this.gradient,
    required this.shadowColor,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final bool locked;
  final Gradient gradient;
  final Color shadowColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.sidi;
    final fg = selected ? Colors.white : p.heading;
    return Semantics(
      button: true,
      selected: selected,
      child: BouncyTap(
        onTap: onTap,
        scaleDown: 0.95,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 68),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            gradient: selected ? gradient : null,
            color: selected ? null : p.tile.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? Colors.white.withValues(alpha: 0.45)
                  : p.border.withValues(alpha: 0.9),
              width: selected ? 1.4 : 1.0,
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: shadowColor.withValues(alpha: 0.38),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.22)
                      : (locked ? p.saffronSoft : p.accentBlue.withValues(alpha: 0.12)),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 19,
                  color: selected
                      ? Colors.white
                      : (locked ? p.saffronText : AppColors.sidiBlue),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 10.5,
                        color: selected
                            ? Colors.white.withValues(alpha: 0.86)
                            : p.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: Colors.white,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Finite 2.8-second confetti burst painter for the Result screen finale.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key});

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<ConfettiBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ConfettiPiece> _pieces;

  @override
  void initState() {
    super.initState();
    final rng = math.Random(2026);
    const palette = [
      AppColors.saffron,
      AppColors.sidiBlue,
      AppColors.azure,
      AppColors.terracotta,
      AppColors.olive,
      Colors.white,
    ];
    _pieces = List.generate(42, (i) {
      return _ConfettiPiece(
        x: rng.nextDouble(),
        startY: -0.08 - rng.nextDouble() * 0.45,
        speed: 0.85 + rng.nextDouble() * 0.9,
        sway: (rng.nextDouble() - 0.5) * 0.14,
        size: 6 + rng.nextDouble() * 6,
        rotation: rng.nextDouble() * math.pi * 2,
        spin: (rng.nextDouble() - 0.5) * 10,
        color: palette[i % palette.length],
        isCircle: i % 3 == 0,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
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
        builder: (context, _) {
          return CustomPaint(
            painter: _ConfettiPainter(
              progress: _controller.value,
              pieces: _pieces,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _ConfettiPiece {
  const _ConfettiPiece({
    required this.x,
    required this.startY,
    required this.speed,
    required this.sway,
    required this.size,
    required this.rotation,
    required this.spin,
    required this.color,
    required this.isCircle,
  });

  final double x;
  final double startY;
  final double speed;
  final double sway;
  final double size;
  final double rotation;
  final double spin;
  final Color color;
  final bool isCircle;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress, required this.pieces});

  final double progress;
  final List<_ConfettiPiece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final fade = progress > 0.72 ? (1.0 - progress) / 0.28 : 1.0;

    for (final p in pieces) {
      final y = (p.startY + progress * p.speed * 1.35) * size.height;
      final x = (p.x + math.sin(progress * math.pi * 2.5 + p.rotation) * p.sway) *
          size.width;
      if (y < -20 || y > size.height + 20) continue;

      final paint = Paint()..color = p.color.withValues(alpha: fade.clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.rotation + progress * p.spin);
      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.55),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
