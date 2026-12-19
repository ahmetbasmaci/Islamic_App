import 'package:flutter_test/flutter_test.dart';
import 'package:zad_almumin/core/extentions/dart_extention.dart';
import 'package:zad_almumin/core/utils/api/ayah/ayah_api.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/features/qiraat_guide/qiraat_guide.dart';
import 'package:zad_almumin/features/quran/data/models/ayah.dart';
import 'package:zad_almumin/features/quran/domain/entities/mushaf_page_layout.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';

void main() {
  group('Quran Extensions & Bug Regression Tests', () {
    test('isBasmalah matches standalone basmalah and rejects An-Naml 27:30', () {
      expect('بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'.isBasmalah, isTrue);
      expect('  بِسْمِ اللَّهِ الرَّحْمَنِ الرَّحِيمِ  '.isBasmalah, isTrue);
      expect(
        'إِنَّهُ مِن سُلَيْمَٰنَ وَإِنَّهُ بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ'.isBasmalah,
        isFalse,
      );
    });

    test('Ayah.fromJson correctly parses haveSajda key', () {
      final ayah = Ayah.fromJson({
        'numberInQuran': 1160,
        'numberInSurah': 206,
        'text': 'إِنَّ ٱلَّذِينَ عِندَ رَبِّكَ',
        'juz': 9,
        'page': 176,
        'haveSajda': true,
        'surahNumber': 7,
      });
      expect(ayah.haveSajda, isTrue);
    });

    test('AyahApi builds valid HTTPS URLs without double slashes', () {
      final api = AyahApi();
      final ayahUrl = api.getAyahDownloadUrl(1, 1, QuranReader.alafasi);
      final zipUrl = api.getSurahZipDownloadUrl(1, QuranReader.warshAbdulBasit);

      expect(ayahUrl.startsWith('https://'), isTrue);
      expect(ayahUrl.endsWith('/001001.mp3'), isTrue);
      expect(zipUrl.startsWith('https://'), isTrue);
      expect(zipUrl.contains('//zips'), isFalse);
      expect(zipUrl.endsWith('/zips/001.zip'), isTrue);
    });
  });

  group('Qiraat & Hafs vs Shubah Comparison Engine Tests', () {
    test('RiwayahCatalog resolves Hafs and Shubah profiles and counterparts', () {
      expect(RiwayahCatalog.hafs.counterpart, QiraahRiwayah.shubahAsim);
      expect(RiwayahCatalog.shubah.counterpart, QiraahRiwayah.hafsAsim);
      expect(RiwayahCatalog.fromStorageKey('shubah_asim'), QiraahRiwayah.shubahAsim);
      expect(RiwayahCatalog.fromStorageKey('unknown'), QiraahRiwayah.hafsAsim);
    });

    test('MushafWord returns exact Hafs/Shubah text and detects diffs bidirectionally', () {
      const diffWord = MushafWord(
        id: 1,
        page: 13,
        lineNumber: 9,
        positionInLine: 4,
        surahNumber: 2,
        ayahNumber: 85,
        wordIndexInAyah: 10,
        isAyahEnd: false,
        hafsText: 'تَعۡمَلُونَ',
        shubahText: 'يَعۡمَلُونَ',
        diffCategory: WordDiffCategory.letters,
      );

      expect(diffWord.hasDiffBetweenHafsAndShubah, isTrue);
      expect(diffWord.textFor(QiraahRiwayah.hafsAsim), 'تَعۡمَلُونَ');
      expect(diffWord.textFor(QiraahRiwayah.shubahAsim), 'يَعۡمَلُونَ');
      expect(diffWord.counterpartTextFor(QiraahRiwayah.hafsAsim), 'يَعۡمَلُونَ');
      expect(diffWord.counterpartTextFor(QiraahRiwayah.shubahAsim), 'تَعۡمَلُونَ');

      const sameWord = MushafWord(
        id: 2,
        page: 1,
        lineNumber: 2,
        positionInLine: 0,
        surahNumber: 1,
        ayahNumber: 1,
        wordIndexInAyah: 0,
        isAyahEnd: false,
        hafsText: 'بِسۡمِ',
      );
      expect(sameWord.hasDiffBetweenHafsAndShubah, isFalse);
      expect(sameWord.textFor(QiraahRiwayah.shubahAsim), 'بِسۡمِ');
    });

    test('QiraatRulesLocalDataSource exposes Imam Asim pair and Shu\'bah rules', () {
      final source = QiraatRulesLocalDataSource();
      final pairs = source.getQariPairs();
      final asim = pairs.firstWhere((p) => p.id == 'asim');
      final rules = source.getPrinciplesForQari('asim');

      expect(asim.isAvailable, isTrue);
      expect(asim.primaryRiwayah, QiraahRiwayah.hafsAsim);
      expect(asim.secondaryRiwayah, QiraahRiwayah.shubahAsim);
      expect(rules.length, greaterThanOrEqualTo(6));
    });
  });
}
