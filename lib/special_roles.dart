/// Optional Undercover special roles layered on top of core roles
/// (`civil`, `undercover`, `mrWhite`).
enum SpecialRole {
  /// Publicly announced after reveal. Breaks every tie vote, even if eliminated.
  goddessOfJustice,

  /// Two players secretly linked; if one is eliminated, the other goes too. (5+ players)
  lovers,

  /// One random living player each round must give clues with gestures only.
  mrMeme,

  /// Secret role: when eliminated, drags one living player down with them. (5+ players)
  revenger,

  /// Two players in a secret duel: first eliminated -2 pts, other +2 pts. (5+ players)
  duelists,

  /// Secret role: after elimination, can still discuss and vote as a ghost.
  ghost,

  /// Each round gives a falafel (random protection or sabotage) to another player. (4+ players)
  falafelVendor,

  /// One-shot comeback: bounces the first majority vote back to a voter.
  boomerang,

  /// Secret role: if voted out first, earns +4 bonus points.
  joyFool,
}

/// The surprise outcome of a Falafel Vendor delivery for a round.
enum FalafelEffect {
  /// Protects the recipient from being eliminated during this round's vote.
  protection,

  /// Sabotages the recipient for this round (-1 point if eliminated).
  sabotage,
}

/// Pure metadata and rules for a [SpecialRole].
class SpecialRoleInfo {
  const SpecialRoleInfo({
    required this.role,
    required this.name,
    required this.shortDescription,
    required this.minPlayers,
    required this.isPublicAtStart,
    this.isPair = false,
  });

  final SpecialRole role;
  final String name;
  final String shortDescription;
  final int minPlayers;
  final bool isPublicAtStart;
  final bool isPair;

  String get jsonValue => role.name;
}

/// Registry of all supported special roles with Tunisian-friendly Arabic copy.
const Map<SpecialRole, SpecialRoleInfo> specialRoleCatalog = {
  SpecialRole.goddessOfJustice: SpecialRoleInfo(
    role: SpecialRole.goddessOfJustice,
    name: 'آلهة العدل',
    shortDescription: 'تتعلن بعد التوزيع. كي يصير تعادل، هي تقرر شكون يخرج حتى لو خرجت.',
    minPlayers: 3,
    isPublicAtStart: true,
  ),
  SpecialRole.lovers: SpecialRoleInfo(
    role: SpecialRole.lovers,
    name: 'العشّاق',
    shortDescription: 'لاعبين يحبّوا بعضهم بالسر. لو خرج واحد، الآخر يخرج معاه وتتكشف هويتهم.',
    minPlayers: 5,
    isPublicAtStart: false,
    isPair: true,
  ),
  SpecialRole.mrMeme: SpecialRoleInfo(
    role: SpecialRole.mrMeme,
    name: 'مستر ميم',
    shortDescription: 'كل جولة لاعب عشوائي يتعلن عليه ولازم يوصف كلمتو بالإشارات فقط.',
    minPlayers: 3,
    isPublicAtStart: true,
  ),
  SpecialRole.revenger: SpecialRoleInfo(
    role: SpecialRole.revenger,
    name: 'المنتقمة',
    shortDescription: 'كي تخرج من اللعبة، تنجم تختار لاعب آخر وتخرّجو معاها.',
    minPlayers: 5,
    isPublicAtStart: false,
  ),
  SpecialRole.duelists: SpecialRoleInfo(
    role: SpecialRole.duelists,
    name: 'المتبارزين',
    shortDescription: 'لاعبين في مبارزة سرية: الأول اللي يخرج يخسر 2 نقاط والثاني يربح 2 نقاط.',
    minPlayers: 5,
    isPublicAtStart: false,
    isPair: true,
  ),
  SpecialRole.ghost: SpecialRoleInfo(
    role: SpecialRole.ghost,
    name: 'الشبح',
    shortDescription: 'حتى بعد ما يخرج، يكمّل يشارك في النقاش ويصوّت مع الباقين.',
    minPlayers: 3,
    isPublicAtStart: false,
  ),
  SpecialRole.falafelVendor: SpecialRoleInfo(
    role: SpecialRole.falafelVendor,
    name: 'بيّاع الفلافل',
    shortDescription: 'كل جولة يعطي فلافل للاعب آخر: حماية من الخروج أو تخريب (-1 نقطة).',
    minPlayers: 4,
    isPublicAtStart: false,
  ),
  SpecialRole.boomerang: SpecialRoleInfo(
    role: SpecialRole.boomerang,
    name: 'البوميرانج',
    shortDescription: 'أول مرة يتصوّت عليه يردّ التصويت على واحد من اللي صوّتوا عليه (مرة وحدة).',
    minPlayers: 3,
    isPublicAtStart: false,
  ),
  SpecialRole.joyFool: SpecialRoleInfo(
    role: SpecialRole.joyFool,
    name: 'المهرّج الفرحان',
    shortDescription: 'لو كان هو أول لاعب يخرج من اللعبة، يربح +4 نقاط إضافية!',
    minPlayers: 3,
    isPublicAtStart: false,
  ),
};

extension SpecialRoleX on SpecialRole {
  SpecialRoleInfo get info => specialRoleCatalog[this]!;

  static SpecialRole? tryParse(Object? raw) {
    if (raw is! String) return null;
    for (final role in SpecialRole.values) {
      if (role.name == raw) return role;
    }
    return null;
  }
}
