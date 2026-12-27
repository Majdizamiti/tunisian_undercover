import 'dart:convert';

import 'package:flutter/services.dart';

import 'pack_validator.dart';
import 'word_pack.dart';

/// Loads and validates starter word packs bundled under `assets/packs/`.
class PackLoader {
  PackLoader({
    AssetBundle? bundle,
    this.manifestPath = defaultManifestPath,
  }) : _bundle = bundle ?? rootBundle;

  /// Default asset path to the bundled pack manifest.
  static const String defaultManifestPath = 'assets/packs/manifest.json';

  final AssetBundle _bundle;
  final String manifestPath;

  /// Reads and parses the bundled [PackManifest].
  Future<PackManifest> loadManifest() async {
    final raw = await _bundle.loadString(manifestPath);
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw FormatException('Manifest at $manifestPath must be a JSON object.');
    }
    return PackManifest.fromJson(Map<String, dynamic>.from(decoded));
  }

  /// Loads, parses, and validates all bundled packs.
  ///
  /// For compliance, adult packs (`PackMode.adult`) are excluded from the
  /// returned list unless [includeAdult] is explicitly `true`.
  /// All packs referenced by the manifest are still validated against each
  /// other so duplicate or reversed pairs are caught immediately.
  Future<List<WordPack>> loadStarterPacks({bool includeAdult = false}) async {
    final manifest = await loadManifest();
    final loaded = <WordPack>[];

    for (final entry in manifest.packs) {
      final rawPack = await _bundle.loadString(entry.assetPath);
      final decoded = jsonDecode(rawPack);
      if (decoded is! Map) {
        throw FormatException(
          'Pack asset at ${entry.assetPath} must be a JSON object.',
        );
      }
      final pack = WordPack.fromJson(Map<String, dynamic>.from(decoded));

      if (pack.id != entry.id ||
          pack.name != entry.name ||
          pack.mode != entry.mode ||
          pack.version != entry.version) {
        throw FormatException(
          'Manifest mismatch for pack "${entry.id}" at ${entry.assetPath}.',
        );
      }

      loaded.add(pack);
    }

    PackValidator.validateCatalog(loaded).throwIfInvalid();
    return PackValidator.filterByMode(loaded, includeAdult: includeAdult);
  }
}
