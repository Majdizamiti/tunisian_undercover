import '../game.dart';
import 'word_pack.dart';

/// Machine-readable category for a validation problem.
enum PackErrorCode {
  invalidPackId,
  duplicatePackId,
  emptyPackName,
  invalidVersion,
  emptyEntries,
  emptyCivilWord,
  emptyUndercoverWord,
  identicalWords,
  duplicatePair,
  reversedPair,
}

/// Describes a single validation failure found in a [WordPack] or pack catalog.
class PackValidationError {
  const PackValidationError({
    required this.code,
    required this.packId,
    required this.message,
    this.entryIndex,
  });

  final PackErrorCode code;
  final String packId;
  final int? entryIndex;
  final String message;

  @override
  String toString() {
    final location = entryIndex == null ? 'pack "$packId"' : 'pack "$packId" entry #$entryIndex';
    return '[$code] $location: $message';
  }
}

/// Result returned by [PackValidator].
class PackValidationResult {
  const PackValidationResult(this.errors);

  final List<PackValidationError> errors;

  bool get isValid => errors.isEmpty;

  /// Throws a [FormatException] listing all errors if validation failed.
  void throwIfInvalid() {
    if (!isValid) {
      throw FormatException(
        'Word pack validation failed (${errors.length} issue(s)):\n'
        '${errors.map((e) => '- $e').join('\n')}',
      );
    }
  }
}

final RegExp _validIdPattern = RegExp(r'^[a-z0-9][a-z0-9_-]*$');

/// Computes a canonical normalized key for duplicate/reversal checks.
///
/// Builds on [normalizeArabicWord] and strips a leading `ال` when the remaining
/// stem has at least 2 characters so variants like `قهوة` and `القهوة` match.
String canonicalWordKey(String input) {
  final normalized = normalizeArabicWord(input);
  if (normalized.startsWith('ال') && normalized.length >= 4) {
    return normalized.substring(2);
  }
  return normalized;
}

/// Validates individual [WordPack]s and cross-pack catalogs.
///
/// Checks enforced:
/// - Pack ID is non-empty, ASCII slug (`[a-z0-9_-]`), and unique across the catalog.
/// - Pack Arabic name is non-empty.
/// - Pack version is `>= 1`.
/// - Pack has at least one entry.
/// - Each entry has non-empty `civil` and `undercover` words that do not normalize to the same word.
/// - No duplicate pair `(A, B)` appears twice (within a pack or across packs).
/// - No reversed pair `(B, A)` conflicts with an existing `(A, B)` (within a pack or across packs).
class PackValidator {
  const PackValidator._();

  /// Validates a single [WordPack].
  static PackValidationResult validatePack(WordPack pack) {
    final errors = <PackValidationError>[];
    final seenOrdered = <String, String>{};
    final seenUnordered = <String, String>{};
    _validateSingle(pack, errors, seenOrdered, seenUnordered);
    return PackValidationResult(List.unmodifiable(errors));
  }

  /// Validates a catalog of [WordPack]s, enforcing unique IDs and rejecting
  /// duplicate or reversed pairs both within and across packs.
  static PackValidationResult validateCatalog(Iterable<WordPack> packs) {
    final errors = <PackValidationError>[];
    final seenPackIds = <String>{};
    final seenOrdered = <String, String>{};
    final seenUnordered = <String, String>{};

    for (final pack in packs) {
      final id = pack.id.trim();
      if (id.isNotEmpty && !seenPackIds.add(id)) {
        errors.add(
          PackValidationError(
            code: PackErrorCode.duplicatePackId,
            packId: id,
            message: 'Duplicate pack ID "$id".',
          ),
        );
      }
      _validateSingle(pack, errors, seenOrdered, seenUnordered);
    }

    return PackValidationResult(List.unmodifiable(errors));
  }

  /// Filters packs by content mode. Adult packs are excluded unless [includeAdult] is `true`.
  static List<WordPack> filterByMode(
    Iterable<WordPack> packs, {
    bool includeAdult = false,
  }) {
    if (includeAdult) return List.unmodifiable(packs);
    return List.unmodifiable(
      packs.where((pack) => pack.mode == PackMode.simple),
    );
  }

  static void _validateSingle(
    WordPack pack,
    List<PackValidationError> errors,
    Map<String, String> seenOrdered,
    Map<String, String> seenUnordered,
  ) {
    final packId = pack.id.trim();

    if (packId.isEmpty || !_validIdPattern.hasMatch(packId)) {
      errors.add(
        PackValidationError(
          code: PackErrorCode.invalidPackId,
          packId: pack.id,
          message:
              'Pack ID must be non-empty lowercase alphanumeric with "_" or "-" (got "${pack.id}").',
        ),
      );
    }

    if (pack.name.trim().isEmpty) {
      errors.add(
        PackValidationError(
          code: PackErrorCode.emptyPackName,
          packId: packId,
          message: 'Pack name must not be empty.',
        ),
      );
    }

    if (pack.version < 1) {
      errors.add(
        PackValidationError(
          code: PackErrorCode.invalidVersion,
          packId: packId,
          message: 'Pack version must be >= 1 (got ${pack.version}).',
        ),
      );
    }

    if (pack.entries.isEmpty) {
      errors.add(
        PackValidationError(
          code: PackErrorCode.emptyEntries,
          packId: packId,
          message: 'Pack must contain at least one word pair entry.',
        ),
      );
      return;
    }

    for (var i = 0; i < pack.entries.length; i++) {
      final entry = pack.entries[i];
      final civilKey = canonicalWordKey(entry.civil);
      final undercoverKey = canonicalWordKey(entry.undercover);

      if (civilKey.isEmpty) {
        errors.add(
          PackValidationError(
            code: PackErrorCode.emptyCivilWord,
            packId: packId,
            entryIndex: i,
            message: 'Civil word must not be empty.',
          ),
        );
        continue;
      }

      if (undercoverKey.isEmpty) {
        errors.add(
          PackValidationError(
            code: PackErrorCode.emptyUndercoverWord,
            packId: packId,
            entryIndex: i,
            message: 'Undercover word must not be empty.',
          ),
        );
        continue;
      }

      if (civilKey == undercoverKey) {
        errors.add(
          PackValidationError(
            code: PackErrorCode.identicalWords,
            packId: packId,
            entryIndex: i,
            message:
                'Civil word "${entry.civil}" and undercover word "${entry.undercover}" are equivalent.',
          ),
        );
        continue;
      }

      final orderedKey = '$civilKey||$undercoverKey';
      final unorderedKey = civilKey.compareTo(undercoverKey) <= 0
          ? '$civilKey||$undercoverKey'
          : '$undercoverKey||$civilKey';

      final previousSame = seenOrdered[orderedKey];
      if (previousSame != null) {
        errors.add(
          PackValidationError(
            code: PackErrorCode.duplicatePair,
            packId: packId,
            entryIndex: i,
            message:
                'Duplicate pair ("${entry.civil}", "${entry.undercover}") already defined in $previousSame.',
          ),
        );
        continue;
      }

      final previousReversed = seenUnordered[unorderedKey];
      if (previousReversed != null) {
        errors.add(
          PackValidationError(
            code: PackErrorCode.reversedPair,
            packId: packId,
            entryIndex: i,
            message:
                'Reversed pair ("${entry.civil}", "${entry.undercover}") conflicts with pair in $previousReversed.',
          ),
        );
        continue;
      }

      final origin = '$packId#$i';
      seenOrdered[orderedKey] = origin;
      seenUnordered[unorderedKey] = origin;
    }
  }
}
