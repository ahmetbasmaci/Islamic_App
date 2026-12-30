import 'dart:math';

import 'package:zad_almumin/core/extentions/dart_extention.dart';

import '../../../quran/quran.dart';

abstract class IQuranQuestionGetRandomPageStartAyahDataSource {
  Future<void> ensureLoaded();
  Ayah getRandomPageStartAyah(int juzFrom, int juzTo, int pageFrom, int pageTo);
}

class QuranQuestionGetRandomPageStartAyahDataSource
    implements IQuranQuestionGetRandomPageStartAyahDataSource {
  List<List<Ayah>> _pagesFirstAyahs = [];
  Future<void>? _loadFuture;
  final IMushafQiraatDataSource mushafQiraatDataSource;

  QuranQuestionGetRandomPageStartAyahDataSource({
    required this.mushafQiraatDataSource,
  });

  @override
  Future<void> ensureLoaded() {
    if (_pagesFirstAyahs.isNotEmpty) return Future.value();
    return _loadFuture ??= loadPagesFirstAyahs();
  }

  Future<void> loadPagesFirstAyahs() async {
    if (_pagesFirstAyahs.isNotEmpty) return;
    final rows = await mushafQiraatDataSource.getAllPageFirstAyahRows();
    if (rows.isEmpty) return;
    final byJuz = <int, List<Ayah>>{};
    for (final row in rows) {
      final juz = (row['juz'] as num).toInt();
      final page = (row['page'] as num).toInt();
      final sNum = (row['surah_number'] as num).toInt();
      final sName = (row['surah_name'] as String?) ?? '';
      final aNum = (row['ayah_number'] as num).toInt();
      final rawText = (row['ayah_text'] as String?) ?? '';
      byJuz.putIfAbsent(juz, () => []).add(
            Ayah(
              numberInQuran: 0,
              number: aNum,
              text: rawText.isBasmalah ? '\n$rawText\n' : rawText,
              juz: juz,
              page: page,
              haveSajda: false,
              surahName: sName,
              surahNumber: sNum,
              isBasmalah: rawText.isBasmalah,
              isMarked: false,
            ),
          );
    }
    final juzKeys = byJuz.keys.toList()..sort();
    _pagesFirstAyahs = juzKeys.map((k) => byJuz[k]!).toList(growable: false);
  }

  @override
  Ayah getRandomPageStartAyah(int juzFrom, int juzTo, int pageFrom, int pageTo) {
    if (_pagesFirstAyahs.isEmpty) return Ayah.empty();

    int randomJuz = juzFrom - 1;
    if (juzTo != juzFrom) {
      randomJuz = (Random().nextInt(juzTo - juzFrom + 1) + juzFrom) - 1;
    }
    randomJuz = randomJuz.clamp(0, _pagesFirstAyahs.length - 1);

    int randomPage = pageFrom - 1;
    if (pageTo != pageFrom) {
      randomPage = (Random().nextInt(pageTo - pageFrom + 1) + pageFrom) - 1;
    }
    final juzPages = _pagesFirstAyahs[randomJuz];
    if (juzPages.isEmpty) return Ayah.empty();
    randomPage = randomPage.clamp(0, juzPages.length - 1);

    return juzPages[randomPage];
  }
}
