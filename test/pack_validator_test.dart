import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game/data/pack_loader.dart';
import 'package:game/data/pack_validator.dart';
import 'package:game/data/word_pack.dart';
import 'package:game/game.dart';

class _MapAssetBundle extends CachingAssetBundle {
  _MapAssetBundle(this.assets);

  final Map<String, String> assets;

  @override
  Future<ByteData> load(String key) async {
    final value = assets[key];
    if (value == null) {
      throw FlutterError('Asset not found: $key');
    }
    final bytes = utf8.encode(value);
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final value = assets[key];
    if (value == null) {
      throw FlutterError('Asset not found: $key');
    }
    return value;
  }
}

void main() {
  group('WordPack JSON serialization', () {
    test('round-trips pack and optional Arabizi fields', () {
      const original = WordPack(
        id: 'sample_pack',
        name: 'تجربة',
        mode: PackMode.simple,
        version: 2,
        entries: [
          WordEntry(
            civil: 'قهوة',
            undercover: 'تاي',
            civilArabizi: '9ahwa',
            undercoverArabizi: 'tay',
          ),
          WordEntry(civil: 'بحر', undercover: 'واد'),
        ],
      );

      final json = original.toJson();
      final decoded = WordPack.fromJson(json);

      expect(decoded.id, 'sample_pack');
      expect(decoded.name, 'تجربة');
      expect(decoded.mode, PackMode.simple);
      expect(decoded.version, 2);
      expect(decoded.wordCount, 4);
      expect(decoded.entries[0].civilArabizi, '9ahwa');
      expect(decoded.entries[1].civilArabizi, isNull);
    });

    test('rejects unknown mode or malformed entry types', () {
      expect(
        () => WordPack.fromJson({
          'id': 'bad',
          'name': 'تجربة',
          'mode': 'kids',
          'version': 1,
          'entries': [],
        }),
        throwsFormatException,
      );

      expect(
        () => WordPack.fromJson({
          'id': 'bad',
          'name': 'تجربة',
          'mode': 'simple',
          'version': 1,
          'entries': [
            {'civil': 123, 'undercover': 'تاي'},
          ],
        }),
        throwsFormatException,
      );
    });

    test('WordEntry integrates directly with Game.start', () {
      const entry = WordEntry(
        civil: 'كسكسي',
        undercover: 'مقرونة',
        civilArabizi: 'couscous',
      );
      final game = Game.start(
        playerNames: ['A', 'B', 'C'],
        wordPair: entry.toWordPair(),
      );
      expect(game.wordPair.civil, 'كسكسي');
      expect(game.wordPair.civilArabizi, 'couscous');
    });
  });

  group('PackValidator rules', () {
    test('reports invalid pack metadata and empty entries', () {
      const invalidPack = WordPack(
        id: 'Bad ID!',
        name: '   ',
        mode: PackMode.simple,
        version: 0,
        entries: [],
      );

      final result = PackValidator.validatePack(invalidPack);
      final codes = result.errors.map((e) => e.code).toSet();

      expect(result.isValid, isFalse);
      expect(codes, contains(PackErrorCode.invalidPackId));
      expect(codes, contains(PackErrorCode.emptyPackName));
      expect(codes, contains(PackErrorCode.invalidVersion));
      expect(codes, contains(PackErrorCode.emptyEntries));
    });

    test('rejects blank and equivalent civil/undercover words', () {
      const pack = WordPack(
        id: 'words',
        name: 'كلمات',
        mode: PackMode.simple,
        version: 1,
        entries: [
          WordEntry(civil: ' ', undercover: 'تاي'),
          WordEntry(civil: 'قهوة', undercover: ''),
          WordEntry(civil: 'القهوة', undercover: 'قهوه'),
        ],
      );

      final codes = PackValidator.validatePack(pack).errors.map((e) => e.code).toList();
      expect(codes, [
        PackErrorCode.emptyCivilWord,
        PackErrorCode.emptyUndercoverWord,
        PackErrorCode.identicalWords,
      ]);
    });

    test('rejects duplicate and reversed pairs within a pack', () {
      const pack = WordPack(
        id: 'dups',
        name: 'مكرر',
        mode: PackMode.simple,
        version: 1,
        entries: [
          WordEntry(civil: 'قهوة', undercover: 'تاي'),
          WordEntry(civil: 'القهوه', undercover: 'التاي'),
          WordEntry(civil: 'تاي', undercover: 'قهوة'),
        ],
      );

      final codes = PackValidator.validatePack(pack).errors.map((e) => e.code).toList();
      expect(codes, [
        PackErrorCode.duplicatePair,
        PackErrorCode.reversedPair,
      ]);
    });

    test('rejects duplicate pack IDs and cross-pack duplicate or reversed pairs', () {
      const packA = WordPack(
        id: 'pack_a',
        name: 'الأول',
        mode: PackMode.simple,
        version: 1,
        entries: [
          WordEntry(civil: 'شط', undercover: 'بيسين'),
          WordEntry(civil: 'بحر', undercover: 'واد'),
        ],
      );
      const packB = WordPack(
        id: 'pack_b',
        name: 'الثاني',
        mode: PackMode.adult,
        version: 1,
        entries: [
          WordEntry(civil: 'بيسين', undercover: 'الشط'),
          WordEntry(civil: 'بحر', undercover: 'واد'),
        ],
      );
      const packDuplicateId = WordPack(
        id: 'pack_a',
        name: 'مكرر',
        mode: PackMode.simple,
        version: 1,
        entries: [
          WordEntry(civil: 'قطوس', undercover: 'كلب'),
        ],
      );

      final result = PackValidator.validateCatalog([packA, packB, packDuplicateId]);
      final codes = result.errors.map((e) => e.code).toSet();

      expect(codes, {
        PackErrorCode.reversedPair,
        PackErrorCode.duplicatePair,
        PackErrorCode.duplicatePackId,
      });
    });

    test('filterByMode hides adult packs unless explicitly enabled', () {
      const simple = WordPack(
        id: 'simple_p',
        name: 'عادي',
        mode: PackMode.simple,
        version: 1,
        entries: [WordEntry(civil: 'تاي', undercover: 'قهوة')],
      );
      const adult = WordPack(
        id: 'adult_p',
        name: 'كبار',
        mode: PackMode.adult,
        version: 1,
        entries: [WordEntry(civil: 'خطوبة', undercover: 'عرس')],
      );

      expect(PackValidator.filterByMode([simple, adult]).map((p) => p.id), ['simple_p']);
      expect(
        PackValidator.filterByMode([simple, adult], includeAdult: true).map((p) => p.id),
        ['simple_p', 'adult_p'],
      );
    });
  });

  group('PackLoader', () {
    test('loads packs via AssetBundle and hides adult packs by default', () async {
      final bundle = _MapAssetBundle({
        PackLoader.defaultManifestPath: jsonEncode({
          'schemaVersion': 1,
          'packs': [
            {
              'id': 's1',
              'name': 'بسيط',
              'mode': 'simple',
              'version': 1,
              'file': 'assets/packs/s1.json',
            },
            {
              'id': 'a1',
              'name': 'كبار',
              'mode': 'adult',
              'version': 1,
              'file': 'assets/packs/a1.json',
            },
          ],
        }),
        'assets/packs/s1.json': jsonEncode({
          'id': 's1',
          'name': 'بسيط',
          'mode': 'simple',
          'version': 1,
          'entries': [
            {'civil': 'كسكسي', 'undercover': 'مقرونة'},
          ],
        }),
        'assets/packs/a1.json': jsonEncode({
          'id': 'a1',
          'name': 'كبار',
          'mode': 'adult',
          'version': 1,
          'entries': [
            {'civil': 'خطوبة', 'undercover': 'عرس'},
          ],
        }),
      });

      final loader = PackLoader(bundle: bundle);
      final defaultPacks = await loader.loadStarterPacks();
      final allPacks = await loader.loadStarterPacks(includeAdult: true);

      expect(defaultPacks.map((p) => p.id), ['s1']);
      expect(allPacks.map((p) => p.id), ['s1', 'a1']);
    });

    test('throws FormatException on manifest metadata mismatch', () async {
      final bundle = _MapAssetBundle({
        PackLoader.defaultManifestPath: jsonEncode({
          'schemaVersion': 1,
          'packs': [
            {
              'id': 's1',
              'name': 'بسيط',
              'mode': 'simple',
              'version': 2,
              'file': 'assets/packs/s1.json',
            },
          ],
        }),
        'assets/packs/s1.json': jsonEncode({
          'id': 's1',
          'name': 'بسيط',
          'mode': 'simple',
          'version': 1,
          'entries': [
            {'civil': 'كسكسي', 'undercover': 'مقرونة'},
          ],
        }),
      });

      final loader = PackLoader(bundle: bundle);
      expect(() => loader.loadStarterPacks(), throwsFormatException);
    });
  });

  group('Bundled starter packs integrity (assets/packs)', () {
    test('all 11 starter packs match manifest, pass validation, and hit 500 words', () {
      final manifestFile = File('assets/packs/manifest.json');
      expect(manifestFile.existsSync(), isTrue);

      final manifest = PackManifest.fromJson(
        Map<String, dynamic>.from(
          jsonDecode(manifestFile.readAsStringSync()) as Map,
        ),
      );
      expect(manifest.packs.length, 11);

      final allPacks = <WordPack>[];
      final nonArabicScriptPattern = RegExp(r'[\u0590-\u05FF\u0400-\u04FF]');
      final arabicLetterPattern = RegExp(r'[\u0600-\u06FF]');

      for (final entry in manifest.packs) {
        final file = File(entry.assetPath);
        expect(file.existsSync(), isTrue, reason: 'Missing ${entry.assetPath}');

        final pack = WordPack.fromJson(
          Map<String, dynamic>.from(
            jsonDecode(file.readAsStringSync()) as Map,
          ),
        );

        expect(pack.id, entry.id);
        expect(pack.name, entry.name);
        expect(pack.mode, entry.mode);
        expect(pack.version, entry.version);

        for (final wordEntry in pack.entries) {
          for (final word in [wordEntry.civil, wordEntry.undercover]) {
            expect(
              arabicLetterPattern.hasMatch(word),
              isTrue,
              reason: 'Expected Arabic letters in "$word" (${pack.id})',
            );
            expect(
              nonArabicScriptPattern.hasMatch(word),
              isFalse,
              reason: 'Unexpected non-Arabic script in "$word" (${pack.id})',
            );
          }
        }

        allPacks.add(pack);
      }

      final validation = PackValidator.validateCatalog(allPacks);
      expect(
        validation.isValid,
        isTrue,
        reason: validation.errors.join('\n'),
      );

      final simplePacks = allPacks.where((p) => p.mode == PackMode.simple);
      final adultPacks = allPacks.where((p) => p.mode == PackMode.adult);

      final simpleWords = simplePacks.fold<int>(0, (sum, p) => sum + p.wordCount);
      final adultWords = adultPacks.fold<int>(0, (sum, p) => sum + p.wordCount);

      expect(simplePacks.length, 8);
      expect(adultPacks.length, 3);
      expect(simpleWords, 360);
      expect(adultWords, 140);
      expect(simpleWords + adultWords, 500);
    });
  });
}
