import '../game.dart';

/// Content classification mode for a word pack.
enum PackMode {
  /// Suitable for all audiences; enabled by default.
  simple('simple'),

  /// Adult themes only (no explicit sexual content or profanity).
  /// Disabled by default and gated behind age confirmation and explicit opt-in.
  adult('adult');

  const PackMode(this.jsonValue);

  /// String value stored in JSON assets and Firestore documents.
  final String jsonValue;

  /// Parses a JSON mode string, returning `null` if unknown.
  static PackMode? tryParse(Object? value) {
    if (value is! String) return null;
    final normalized = value.trim().toLowerCase();
    for (final mode in PackMode.values) {
      if (mode.jsonValue == normalized) return mode;
    }
    return null;
  }
}

/// A single word pair entry inside a [WordPack].
class WordEntry {
  const WordEntry({
    required this.civil,
    required this.undercover,
    this.civilArabizi,
    this.undercoverArabizi,
  });

  /// Secret word shown to civilians (Arabic).
  final String civil;

  /// Secret word shown to undercover infiltrators (Arabic).
  final String undercover;

  /// Optional Arabizi spelling of [civil].
  final String? civilArabizi;

  /// Optional Arabizi spelling of [undercover].
  final String? undercoverArabizi;

  /// Creates a [WordEntry] from a JSON map.
  ///
  /// Throws [FormatException] if required string fields are missing or malformed.
  factory WordEntry.fromJson(Map<String, dynamic> json) {
    final civil = json['civil'];
    final undercover = json['undercover'];
    final civilArabizi = json['civilArabizi'];
    final undercoverArabizi = json['undercoverArabizi'];

    if (civil is! String) {
      throw const FormatException('WordEntry.civil must be a string.');
    }
    if (undercover is! String) {
      throw const FormatException('WordEntry.undercover must be a string.');
    }
    if (civilArabizi != null && civilArabizi is! String) {
      throw const FormatException('WordEntry.civilArabizi must be a string or null.');
    }
    if (undercoverArabizi != null && undercoverArabizi is! String) {
      throw const FormatException(
        'WordEntry.undercoverArabizi must be a string or null.',
      );
    }

    return WordEntry(
      civil: civil.trim(),
      undercover: undercover.trim(),
      civilArabizi: _cleanOptional(civilArabizi as String?),
      undercoverArabizi: _cleanOptional(undercoverArabizi as String?),
    );
  }

  /// Serializes this entry into JSON format.
  Map<String, dynamic> toJson() {
    return {
      'civil': civil,
      'undercover': undercover,
      if (civilArabizi != null) 'civilArabizi': civilArabizi,
      if (undercoverArabizi != null) 'undercoverArabizi': undercoverArabizi,
    };
  }

  /// Converts this entry into a [WordPair] for [Game.start].
  WordPair toWordPair() {
    return WordPair(
      civil: civil,
      undercover: undercover,
      civilArabizi: civilArabizi,
      undercoverArabizi: undercoverArabizi,
    );
  }

  static String? _cleanOptional(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}

/// A versioned category pack of Tunisian derja word pairs.
class WordPack {
  const WordPack({
    required this.id,
    required this.name,
    required this.mode,
    required this.version,
    required this.entries,
  });

  /// Unique stable identifier for this category (e.g. `food`, `nightlife`).
  final String id;

  /// Arabic display name of this category.
  final String name;

  /// Whether this pack is [PackMode.simple] or [PackMode.adult].
  final PackMode mode;

  /// Monotonically increasing positive pack version.
  final int version;

  /// List of word pair entries in this pack.
  final List<WordEntry> entries;

  /// Number of individual words (`entries.length * 2`).
  int get wordCount => entries.length * 2;

  /// Parses a [WordPack] from a JSON map.
  ///
  /// Throws [FormatException] if the structure or field types are invalid.
  factory WordPack.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final modeValue = json['mode'];
    final version = json['version'];
    final rawEntries = json['entries'];

    if (id is! String) {
      throw const FormatException('WordPack.id must be a string.');
    }
    if (name is! String) {
      throw const FormatException('WordPack.name must be a string.');
    }
    final mode = PackMode.tryParse(modeValue);
    if (mode == null) {
      throw FormatException(
        'WordPack.mode must be "simple" or "adult" (got $modeValue).',
      );
    }
    if (version is! int) {
      throw const FormatException('WordPack.version must be an integer.');
    }
    if (rawEntries is! List) {
      throw const FormatException('WordPack.entries must be a list.');
    }

    final entries = <WordEntry>[];
    for (var i = 0; i < rawEntries.length; i++) {
      final item = rawEntries[i];
      if (item is! Map) {
        throw FormatException('WordPack.entries[$i] must be a JSON object.');
      }
      entries.add(WordEntry.fromJson(Map<String, dynamic>.from(item)));
    }

    return WordPack(
      id: id.trim(),
      name: name.trim(),
      mode: mode,
      version: version,
      entries: List.unmodifiable(entries),
    );
  }

  /// Serializes this pack to JSON format.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'mode': mode.jsonValue,
      'version': version,
      'entries': entries.map((e) => e.toJson()).toList(),
    };
  }
}

/// Metadata entry for a pack listed in `manifest.json` (local assets or Firestore).
class PackManifestEntry {
  const PackManifestEntry({
    required this.id,
    required this.name,
    required this.mode,
    required this.version,
    required this.assetPath,
  });

  final String id;
  final String name;
  final PackMode mode;
  final int version;
  final String assetPath;

  factory PackManifestEntry.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final mode = PackMode.tryParse(json['mode']);
    final version = json['version'];
    final file = json['file'];

    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Manifest entry id must be a non-empty string.');
    }
    if (name is! String || name.trim().isEmpty) {
      throw const FormatException('Manifest entry name must be a non-empty string.');
    }
    if (mode == null) {
      throw FormatException('Manifest entry mode must be "simple" or "adult" (got ${json['mode']}).');
    }
    if (version is! int || version < 1) {
      throw const FormatException('Manifest entry version must be a positive integer.');
    }
    if (file is! String || file.trim().isEmpty) {
      throw const FormatException('Manifest entry file must be a non-empty string.');
    }

    return PackManifestEntry(
      id: id.trim(),
      name: name.trim(),
      mode: mode,
      version: version,
      assetPath: file.trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'mode': mode.jsonValue,
      'version': version,
      'file': assetPath,
    };
  }
}

/// Manifest listing starter packs and their versions.
class PackManifest {
  const PackManifest({
    required this.schemaVersion,
    required this.packs,
  });

  final int schemaVersion;
  final List<PackManifestEntry> packs;

  factory PackManifest.fromJson(Map<String, dynamic> json) {
    final schemaVersion = json['schemaVersion'];
    final rawPacks = json['packs'];
    if (schemaVersion is! int || schemaVersion < 1) {
      throw const FormatException('Manifest schemaVersion must be a positive integer.');
    }
    if (rawPacks is! List) {
      throw const FormatException('Manifest packs must be a list.');
    }

    final packs = <PackManifestEntry>[];
    for (var i = 0; i < rawPacks.length; i++) {
      final item = rawPacks[i];
      if (item is! Map) {
        throw FormatException('Manifest packs[$i] must be a JSON object.');
      }
      packs.add(PackManifestEntry.fromJson(Map<String, dynamic>.from(item)));
    }

    return PackManifest(
      schemaVersion: schemaVersion,
      packs: List.unmodifiable(packs),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'schemaVersion': schemaVersion,
      'packs': packs.map((p) => p.toJson()).toList(),
    };
  }
}
