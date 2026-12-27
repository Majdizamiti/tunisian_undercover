import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';

import '../game.dart';
import '../special_roles.dart';

/// Image assets and visual metadata for [SpecialRole].
extension SpecialRoleVisualX on SpecialRole {
  /// Path to the dedicated PNG image asset for this special role.
  String get assetPath => switch (this) {
        SpecialRole.goddessOfJustice => 'assets/roles/goddess_of_justice.png',
        SpecialRole.lovers => 'assets/roles/lovers.png',
        SpecialRole.mrMeme => 'assets/roles/mr_meme.png',
        SpecialRole.revenger => 'assets/roles/revenger.png',
        SpecialRole.duelists => 'assets/roles/duelists.png',
        SpecialRole.ghost => 'assets/roles/ghost.png',
        SpecialRole.falafelVendor => 'assets/roles/falafel_vendor.png',
        SpecialRole.boomerang => 'assets/roles/boomerang.png',
        SpecialRole.joyFool => 'assets/roles/joy_fool.png',
      };

  /// Primary theme color associated with this role.
  Color get color => switch (this) {
        SpecialRole.goddessOfJustice => const Color(0xFFFFC812),
        SpecialRole.lovers => const Color(0xFFFF5CA8),
        SpecialRole.mrMeme => const Color(0xFFB980FF),
        SpecialRole.revenger => const Color(0xFFFF5C3D),
        SpecialRole.duelists => const Color(0xFF38BDF8),
        SpecialRole.ghost => const Color(0xFFA78BFA),
        SpecialRole.falafelVendor => const Color(0xFF34D399),
        SpecialRole.boomerang => const Color(0xFF22D3EE),
        SpecialRole.joyFool => const Color(0xFFFFB020),
      };

  /// Secondary accent color for gradients and glow effects.
  Color get accentColor => switch (this) {
        SpecialRole.goddessOfJustice => const Color(0xFFFFE066),
        SpecialRole.lovers => const Color(0xFFFF8FC7),
        SpecialRole.mrMeme => const Color(0xFFE0AAFF),
        SpecialRole.revenger => const Color(0xFFFF8A5B),
        SpecialRole.duelists => const Color(0xFF7DD3FC),
        SpecialRole.ghost => const Color(0xFFC4B5FD),
        SpecialRole.falafelVendor => const Color(0xFF6EE7B7),
        SpecialRole.boomerang => const Color(0xFF67E8F9),
        SpecialRole.joyFool => const Color(0xFFFFD166),
      };

  /// Fallback icon if asset image is unavailable.
  IconData get icon => switch (this) {
        SpecialRole.goddessOfJustice => Icons.gavel_rounded,
        SpecialRole.lovers => Icons.favorite_rounded,
        SpecialRole.mrMeme => Icons.sign_language_rounded,
        SpecialRole.revenger => Icons.bolt_rounded,
        SpecialRole.duelists => Icons.sports_kabaddi_rounded,
        SpecialRole.ghost => Icons.air_rounded,
        SpecialRole.falafelVendor => Icons.lunch_dining_rounded,
        SpecialRole.boomerang => Icons.u_turn_left_rounded,
        SpecialRole.joyFool => Icons.sentiment_very_satisfied_rounded,
      };
}

/// Image assets and visual metadata for core game [Role].
extension RoleVisualX on Role {
  String get assetPath => switch (this) {
        Role.civil => 'assets/roles/civil.png',
        Role.undercover => 'assets/roles/undercover.png',
        Role.mrWhite => 'assets/roles/mr_white.png',
      };

  Color get color => switch (this) {
        Role.civil => const Color(0xFF2FE38A),
        Role.undercover => const Color(0xFF2FE38A),
        Role.mrWhite => const Color(0xFFFFC812),
      };

  IconData get icon => switch (this) {
        Role.civil => Icons.verified_rounded,
        Role.undercover => Icons.theater_comedy_rounded,
        Role.mrWhite => Icons.psychology_rounded,
      };

  /// Dramatic reveal copy & gradient shown when a player flips their card.
  RoleRevealInfo get revealInfo => switch (this) {
        Role.civil => const RoleRevealInfo(
            title: 'مدني',
            tagline: 'أنت من الجماعة!',
            instruction:
                'خبّي كلمتك، سمّع تلميحات ذكية وخلي الدخيل ينكشف!',
            colors: [Color(0xFF2FE38A), Color(0xFF17C8D6)],
          ),
        Role.undercover => const RoleRevealInfo(
            title: 'دخيل',
            tagline: 'تظاهر إنّك عادي!',
            instruction:
                'كلمتك قريبة أما مختلفة. امتزج مع الجماعة وما تنكشفش!',
            colors: [Color(0xFF2FE38A), Color(0xFF17C8D6)],
          ),
        Role.mrWhite => const RoleRevealInfo(
            title: 'مستر وايت',
            tagline: 'بلا كلمة سرية!',
            instruction:
                'اسمع التلميحات مليح وحاول تفهم كلمة الجماعة قبل ما يكتشفوك!',
            colors: [Color(0xFFFFE066), Color(0xFFFF9F1C)],
          ),
      };
}

/// Copy and accent gradient for the role-reveal card face.
class RoleRevealInfo {
  const RoleRevealInfo({
    required this.title,
    required this.tagline,
    required this.instruction,
    required this.colors,
  });

  final String title;
  final String tagline;
  final String instruction;
  final List<Color> colors;

  Color get primary => colors.first;
  Color get secondary => colors.last;
}

/// Rich image widget rendering the image for a [SpecialRole] with optional
/// pulse, glow, floating aura, and particle animations.
class SpecialRoleImage extends StatefulWidget {
  const SpecialRoleImage({
    super.key,
    required this.role,
    this.size = 48.0,
    this.showBorder = true,
    this.showShadow = true,
    this.animated = false,
    this.pulse = false,
    this.glow = false,
    this.rotate = false,
    this.borderColor,
  });

  final SpecialRole role;
  final double size;
  final bool showBorder;
  final bool showShadow;
  final bool animated;
  final bool pulse;
  final bool glow;
  final bool rotate;
  final Color? borderColor;

  @override
  State<SpecialRoleImage> createState() => _SpecialRoleImageState();
}

class _SpecialRoleImageState extends State<SpecialRoleImage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (_shouldAnimate(widget)) {
      _startBurst();
    }
  }

  bool _shouldAnimate(SpecialRoleImage w) =>
      w.animated || w.pulse || w.glow || w.rotate;

  void _startBurst() {
    _animController.repeat(reverse: true, count: 3);
  }

  @override
  void didUpdateWidget(covariant SpecialRoleImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldAnimate = _shouldAnimate(widget);
    if (shouldAnimate && !_shouldAnimate(oldWidget)) {
      _startBurst();
    } else if (!shouldAnimate && _animController.isAnimating) {
      _animController.stop();
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.role;
    final size = widget.size;
    final bColor = widget.borderColor ?? role.color;

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        final animVal = _animController.value;
        final scale = widget.pulse ? 1.0 + (math.sin(animVal * math.pi) * 0.06) : 1.0;
        final floatY = widget.animated ? math.sin(animVal * 2 * math.pi) * 3.0 : 0.0;
        final rotation = widget.rotate ? animVal * 0.1 : 0.0;
        final glowAlpha = widget.glow ? (0.2 + (math.sin(animVal * math.pi) * 0.25)) : 0.15;

        return Transform.translate(
          offset: Offset(0, floatY),
          child: Transform.rotate(
            angle: rotation,
            child: Transform.scale(
              scale: scale,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    if (widget.showShadow || widget.glow)
                      BoxShadow(
                        color: role.color.withValues(alpha: glowAlpha),
                        blurRadius: size * 0.3,
                        spreadRadius: widget.glow ? size * 0.06 : 0,
                      ),
                  ],
                ),
                child: ClipOval(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Radial background gradient fill
                      Container(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              role.accentColor.withValues(alpha: 0.25),
                              role.color.withValues(alpha: 0.12),
                            ],
                          ),
                        ),
                      ),
                      // Dedicated Image Asset
                      Image.asset(
                        role.assetPath,
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          // Vector illustration painter fallback if asset missing
                          return CustomPaint(
                            size: Size(size, size),
                            painter: _RoleVectorPainter(
                              roleColor: role.color,
                              accentColor: role.accentColor,
                              iconData: role.icon,
                            ),
                          );
                        },
                      ),
                      // Optional outer border ring
                      if (widget.showBorder)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: bColor.withValues(alpha: 0.85),
                                width: (size * 0.045).clamp(1.5, 3.5),
                              ),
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
      },
    );
  }
}

/// Image widget rendering core game [Role] images (`civil`, `undercover`, `mrWhite`).
class RoleImage extends StatelessWidget {
  const RoleImage({
    super.key,
    required this.role,
    this.size = 48.0,
    this.showBorder = true,
    this.showShadow = true,
    this.borderColor,
  });

  final Role role;
  final double size;
  final bool showBorder;
  final bool showShadow;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final bColor = borderColor ?? role.color;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          if (showShadow)
            BoxShadow(
              color: role.color.withValues(alpha: 0.2),
              blurRadius: size * 0.25,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    role.color.withValues(alpha: 0.22),
                    role.color.withValues(alpha: 0.08),
                  ],
                ),
              ),
            ),
            Image.asset(
              role.assetPath,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return CustomPaint(
                  size: Size(size, size),
                  painter: _RoleVectorPainter(
                    roleColor: role.color,
                    accentColor: role.color,
                    iconData: role.icon,
                  ),
                );
              },
            ),
            if (showBorder)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: bColor.withValues(alpha: 0.85),
                      width: (size * 0.045).clamp(1.5, 3.5),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Compact badge widget displaying the role image avatar + role title.
class SpecialRoleBadgeImage extends StatelessWidget {
  const SpecialRoleBadgeImage({
    super.key,
    required this.role,
    this.labelOverride,
    this.imageSize = 22.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  });

  final SpecialRole role;
  final String? labelOverride;
  final double imageSize;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: role.color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(
          color: role.color.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SpecialRoleImage(
            role: role,
            size: imageSize,
            showBorder: false,
            showShadow: false,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              labelOverride ?? role.info.name,
              style: TextStyle(
                color: role.color,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Full animated banner displayed during gameplay events for a [SpecialRole].
class SpecialRoleEventBanner extends StatefulWidget {
  const SpecialRoleEventBanner({
    super.key,
    required this.role,
    required this.title,
    required this.description,
    this.actionWidget,
    this.pulseColor,
  });

  final SpecialRole role;
  final String title;
  final String description;
  final Widget? actionWidget;
  final Color? pulseColor;

  @override
  State<SpecialRoleEventBanner> createState() => _SpecialRoleEventBannerState();
}

class _SpecialRoleEventBannerState extends State<SpecialRoleEventBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true, count: 2);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.role;
    final color = widget.pulseColor ?? role.color;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final glowVal = math.sin(_controller.value * math.pi) * 0.2;
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.18 + glowVal),
                role.accentColor.withValues(alpha: 0.08 + glowVal / 2),
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: color.withValues(alpha: 0.6 + glowVal),
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.15 + glowVal / 2),
                blurRadius: 16,
                spreadRadius: 1,
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              SpecialRoleImage(
                role: role,
                size: 56,
                animated: true,
                pulse: true,
                glow: true,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      widget.description,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                    if (widget.actionWidget != null) ...[
                      const SizedBox(height: 8),
                      widget.actionWidget!,
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Floating particles overlay widget rendered behind/around special role images.
class SpecialRoleParticles extends StatefulWidget {
  const SpecialRoleParticles({
    super.key,
    required this.role,
    this.child,
  });

  final SpecialRole role;
  final Widget? child;

  @override
  State<SpecialRoleParticles> createState() => _SpecialRoleParticlesState();
}

class _SpecialRoleParticlesState extends State<SpecialRoleParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  final math.Random _random = math.Random(42);
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(count: 2);

    _particles = List.generate(
      12,
      (index) => _Particle(
        x: _random.nextDouble(),
        y: _random.nextDouble(),
        speed: 0.2 + _random.nextDouble() * 0.4,
        size: 3.0 + _random.nextDouble() * 4.0,
        alpha: 0.3 + _random.nextDouble() * 0.6,
      ),
    );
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
      builder: (context, child) {
        return CustomPaint(
          foregroundPainter: _ParticlePainter(
            particles: _particles,
            progress: _controller.value,
            color: widget.role.accentColor,
          ),
          child: widget.child,
        );
      },
    );
  }
}

class _Particle {
  _Particle({
    required this.x,
    required this.y,
    required this.speed,
    required this.size,
    required this.alpha,
  });

  final double x;
  final double y;
  final double speed;
  final double size;
  final double alpha;
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter({
    required this.particles,
    required this.progress,
    required this.color,
  });

  final List<_Particle> particles;
  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final p in particles) {
      final y = (p.y - (progress * p.speed)) % 1.0;
      final offset = Offset(p.x * size.width, y * size.height);
      paint.color = color.withValues(alpha: p.alpha * (0.4 + math.sin(progress * math.pi * 2) * 0.3));
      canvas.drawCircle(offset, p.size, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter oldDelegate) => true;
}

/// Fallback custom vector illustration painter if PNG asset image is unavailable.
class _RoleVectorPainter extends CustomPainter {
  _RoleVectorPainter({
    required this.roleColor,
    required this.accentColor,
    required this.iconData,
  });

  final Color roleColor;
  final Color accentColor;
  final IconData iconData;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // Background gradient circle
    final bgPaint = Paint()
      ..shader = RadialGradient(
        colors: [accentColor, roleColor],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, bgPaint);

    // Decorative inner sparkle ring
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(center, radius * 0.82, ringPaint);

    // Render Material icon glyph as vector text painter
    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(iconData.codePoint),
        style: TextStyle(
          fontSize: size.width * 0.52,
          fontFamily: iconData.fontFamily,
          package: iconData.fontPackage,
          color: Colors.white,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: 0.3),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
      ),
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        center.dx - (textPainter.width / 2),
        center.dy - (textPainter.height / 2),
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _RoleVectorPainter oldDelegate) => false;
}
