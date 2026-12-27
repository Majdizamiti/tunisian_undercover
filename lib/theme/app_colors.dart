import 'package:material_ui/material_ui.dart';

/// Vibrant night-party palette: electric indigo, neon cyan, saffron gold and
/// rose neon accents on deep twilight surfaces.
class AppColors {
  const AppColors._();

  /// Electric royal blue for primary actions and gradients.
  static const Color sidiBlue = Color(0xFF5478FF);

  /// Neon cyan highlight for gradients and active glows.
  static const Color azure = Color(0xFF2FD0FF);

  /// Deep indigo for rich hero gradients and accents.
  static const Color deepBlue = Color(0xFF171046);

  /// Near-black violet for dramatic shadows and night depth.
  static const Color midnight = Color(0xFF08051A);

  /// Deep violet tile tint for subtle panels, chips and selected states.
  static const Color skyTile = Color(0xFF241C4D);

  /// Subtle violet border on dark cards.
  static const Color tileBorder = Color(0xFF3A3070);

  /// Deep twilight wall background.
  static const Color wallWhite = Color(0xFF0D0922);

  /// Elevated dark card surface.
  static const Color surfaceWhite = Color(0xFF191338);

  /// Tunisian saffron / door-accent gold.
  static const Color saffron = Color(0xFFFFC812);

  /// Deeper warm gold for button gradients.
  static const Color saffronDeep = Color(0xFFF5A300);

  /// Bright saffron for text and icons on dark surfaces.
  static const Color saffronDark = Color(0xFFFFD84D);

  /// Gold accent used for CTA buttons and highlights.

  /// Soft amber tint for accent badges and highlights.
  static const Color saffronSoft = Color(0xFF3A2E0E);

  /// Dark ink used on bright gold buttons.
  static const Color ink = Color(0xFF112035);

  /// Muted lavender text on dark surfaces.
  static const Color mutedInk = Color(0xFFB8AFE0);

  /// Neon green (civilian win / safe confirmation).
  static const Color olive = Color(0xFF2FE38A);

  /// Soft green wash on dark surfaces.
  static const Color oliveSoft = Color(0xFF0F3324);

  /// Hot rose red (elimination / danger / infiltrator).
  static const Color terracotta = Color(0xFFFF3D6E);

  /// Warm coral-orange for dramatic vote highlights.
  static const Color coral = Color(0xFFFF7A59);

  /// Soft rose wash on dark surfaces.
  static const Color terracottaSoft = Color(0xFF3A1426);

  /// Vibrant high-contrast avatar colors for up to 12 players.
  static const List<Color> avatarPalette = [
    Color(0xFF5478FF), // Electric royal blue
    Color(0xFFFF3D6E), // Hot rose
    Color(0xFF2FE38A), // Neon green
    Color(0xFFA56BFF), // Ultra violet
    Color(0xFF17C8D6), // Lagoon cyan
    Color(0xFFFF9F1C), // Tangerine
    Color(0xFF4361EE), // Ultramarine
    Color(0xFFFF4FA3), // Bougainvillea pink
    Color(0xFF8AC926), // Lime
    Color(0xFFC77DFF), // Orchid
    Color(0xFF00B4D8), // Sea glass
    Color(0xFF7B61FF), // Twilight violet
  ];

  static Color avatarForIndex(int index) {
    return avatarPalette[index % avatarPalette.length];
  }

  /// Dramatic twilight indigo/royal-blue gradient.
  static const LinearGradient heroGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [
      Color(0xFF07041A),
      Color(0xFF151052),
      Color(0xFF25206E),
      Color(0xFF3F55E8),
    ],
    stops: [0.0, 0.36, 0.70, 1.0],
  );

  /// Warm Tunisian saffron gold gradient for high-energy CTAs.
  static const LinearGradient goldGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFE066), Color(0xFFFFC812), Color(0xFFF5A300)],
  );

  /// Dramatic hot-rose gradient for elimination actions.
  static const LinearGradient dangerGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [coral, Color(0xFFFF3D6E), Color(0xFFB31646)],
  );

  /// Neon green celebration gradient.
  static const LinearGradient oliveGradient = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF5CF2A8), Color(0xFF12B76A)],
  );

  /// Soft blue-tinted elevation shadow.
  static List<BoxShadow> softShadow({Color? color, double blur = 18, double y = 8}) {
    final tint = color ?? deepBlue;
    return [
      BoxShadow(
        color: tint.withValues(alpha: 0.12),
        blurRadius: blur,
        offset: Offset(0, y),
      ),
      BoxShadow(
        color: tint.withValues(alpha: 0.05),
        blurRadius: 4,
        offset: const Offset(0, 2),
      ),
    ];
  }
}

/// Adaptive Sidi Bou Said surface & ink palette for Light (day) and Dark (night) modes.
@immutable
class SidiPalette extends ThemeExtension<SidiPalette> {
  const SidiPalette({
    required this.isDark,
    required this.wall,
    required this.surface,
    required this.tile,
    required this.border,
    required this.heading,
    required this.ink,
    required this.mutedInk,
    required this.accentBlue,
    required this.saffron,
    required this.saffronSoft,
    required this.saffronText,
    required this.oliveSoft,
    required this.oliveText,
    required this.terracottaSoft,
    required this.terracottaText,
    required this.heroGradient,
  });

  final bool isDark;
  final Color wall;
  final Color surface;
  final Color tile;
  final Color border;
  final Color heading;
  final Color ink;
  final Color mutedInk;
  final Color accentBlue;
  final Color saffron;
  final Color saffronSoft;
  final Color saffronText;
  final Color oliveSoft;
  final Color oliveText;
  final Color terracottaSoft;
  final Color terracottaText;
  final LinearGradient heroGradient;

  /// "Twilight" — royal indigo & neon cyan with warm gold (default theme).
  static const SidiPalette light = SidiPalette(
    isDark: false,
    wall: Color(0xFF0D0922),
    surface: Color(0xFF191338),
    tile: Color(0xFF231B4A),
    border: Color(0xFF3A2F6E),
    heading: Color(0xFFFFFFFF),
    ink: Color(0xFFF5F1FF),
    mutedInk: Color(0xFFB8AFE0),
    accentBlue: Color(0xFF7CD4FF),
    saffron: Color(0xFFFFC812),
    saffronSoft: Color(0xFF3A2E0E),
    saffronText: Color(0xFFFFD84D),
    oliveSoft: Color(0xFF0F3324),
    oliveText: Color(0xFF4FF0A1),
    terracottaSoft: Color(0xFF3A1426),
    terracottaText: Color(0xFFFF7E9D),
    heroGradient: LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [
        Color(0xFF07041A),
        Color(0xFF151052),
        Color(0xFF25206E),
        Color(0xFF3F55E8),
      ],
      stops: [0.0, 0.36, 0.70, 1.0],
    ),
  );

  /// "Midnight" — obsidian violet with electric pink, cyan and gold.
  static const SidiPalette dark = SidiPalette(
    isDark: true,
    wall: Color(0xFF070411),
    surface: Color(0xFF120D26),
    tile: Color(0xFF1C1536),
    border: Color(0xFF312552),
    heading: Color(0xFFFFFFFF),
    ink: Color(0xFFF2EDFF),
    mutedInk: Color(0xFFA99CCB),
    accentBlue: Color(0xFF2FE0FF),
    saffron: Color(0xFFFFC812),
    saffronSoft: Color(0xFF332708),
    saffronText: Color(0xFFFFD84D),
    oliveSoft: Color(0xFF0C2B1D),
    oliveText: Color(0xFF4BF09A),
    terracottaSoft: Color(0xFF32101F),
    terracottaText: Color(0xFFFF6B93),
    heroGradient: LinearGradient(
      begin: Alignment.topRight,
      end: Alignment.bottomLeft,
      colors: [
        Color(0xFF05030D),
        Color(0xFF100726),
        Color(0xFF2A1058),
        Color(0xFF6B21D6),
        Color(0xFFA02BE0),
      ],
      stops: [0.0, 0.30, 0.60, 0.84, 1.0],
    ),
  );

  @override
  SidiPalette copyWith({
    bool? isDark,
    Color? wall,
    Color? surface,
    Color? tile,
    Color? border,
    Color? heading,
    Color? ink,
    Color? mutedInk,
    Color? accentBlue,
    Color? saffron,
    Color? saffronSoft,
    Color? saffronText,
    Color? oliveSoft,
    Color? oliveText,
    Color? terracottaSoft,
    Color? terracottaText,
    LinearGradient? heroGradient,
  }) {
    return SidiPalette(
      isDark: isDark ?? this.isDark,
      wall: wall ?? this.wall,
      surface: surface ?? this.surface,
      tile: tile ?? this.tile,
      border: border ?? this.border,
      heading: heading ?? this.heading,
      ink: ink ?? this.ink,
      mutedInk: mutedInk ?? this.mutedInk,
      accentBlue: accentBlue ?? this.accentBlue,
      saffron: saffron ?? this.saffron,
      saffronSoft: saffronSoft ?? this.saffronSoft,
      saffronText: saffronText ?? this.saffronText,
      oliveSoft: oliveSoft ?? this.oliveSoft,
      oliveText: oliveText ?? this.oliveText,
      terracottaSoft: terracottaSoft ?? this.terracottaSoft,
      terracottaText: terracottaText ?? this.terracottaText,
      heroGradient: heroGradient ?? this.heroGradient,
    );
  }

  @override
  SidiPalette lerp(covariant ThemeExtension<SidiPalette>? other, double t) {
    if (other is! SidiPalette) return this;
    return SidiPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      wall: Color.lerp(wall, other.wall, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      tile: Color.lerp(tile, other.tile, t)!,
      border: Color.lerp(border, other.border, t)!,
      heading: Color.lerp(heading, other.heading, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      accentBlue: Color.lerp(accentBlue, other.accentBlue, t)!,
      saffron: Color.lerp(saffron, other.saffron, t)!,
      saffronSoft: Color.lerp(saffronSoft, other.saffronSoft, t)!,
      saffronText: Color.lerp(saffronText, other.saffronText, t)!,
      oliveSoft: Color.lerp(oliveSoft, other.oliveSoft, t)!,
      oliveText: Color.lerp(oliveText, other.oliveText, t)!,
      terracottaSoft: Color.lerp(terracottaSoft, other.terracottaSoft, t)!,
      terracottaText: Color.lerp(terracottaText, other.terracottaText, t)!,
      heroGradient: t < 0.5 ? heroGradient : other.heroGradient,
    );
  }

  /// Subtle elevation shadow tuned for light or dark surfaces.
  List<BoxShadow> shadow({Color? color, double blur = 18, double y = 8}) {
    final tint = isDark ? Colors.black : (color ?? AppColors.deepBlue);
    final alpha = isDark ? 0.36 : 0.12;
    return [
      BoxShadow(
        color: tint.withValues(alpha: alpha),
        blurRadius: blur,
        offset: Offset(0, y),
      ),
      if (!isDark)
        BoxShadow(
          color: tint.withValues(alpha: 0.05),
          blurRadius: 4,
          offset: const Offset(0, 2),
        ),
    ];
  }
}

extension SidiPaletteContext on BuildContext {
  SidiPalette get sidi =>
      Theme.of(this).extension<SidiPalette>() ?? SidiPalette.light;
}
