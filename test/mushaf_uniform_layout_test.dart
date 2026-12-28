import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zad_almumin/features/quran/domain/entities/mushaf_page_layout.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/features/quran/presentation/widgets/mushaf_lines/mushaf_15_line_page.dart';

MushafPageLayout _buildDensePage({
  int pageNumber = 508,
  int lineCount = 15,
  bool withDiffs = false,
}) {
  const sampleWords = <String>[
    'إِنَّ',
    'ٱللَّهَ',
    'يُدۡخِلُ',
    'ٱلَّذِينَ',
    'ءَامَنُواْ',
    'وَعَمِلُواْ',
    'ٱلصَّٰلِحَٰتِ',
    'جَنَّٰتٖ',
    'تَجۡرِي',
  ];

  int wordId = 1;
  final lines = List<MushafLine>.generate(lineCount, (lineIdx) {
    final lineNumber = lineIdx + 1;
    final words = List<MushafWord>.generate(sampleWords.length, (wordIdx) {
      final isDiff = withDiffs && wordIdx == 2;
      return MushafWord(
        id: wordId++,
        page: pageNumber,
        lineNumber: lineNumber,
        positionInLine: wordIdx + 1,
        surahNumber: 47,
        ayahNumber: 12 + lineIdx,
        wordIndexInAyah: wordIdx + 1,
        isAyahEnd: false,
        hafsText: sampleWords[wordIdx],
        shubahText: isDiff ? 'يُدۡخَلُ' : null,
      );
    });
    return MushafLine(
      page: pageNumber,
      lineNumber: lineNumber,
      lineType: MushafLineType.ayah,
      surahNumber: 47,
      surahNameAr: 'مُحَمَّد',
      isCentered: false,
      words: words,
    );
  });

  return MushafPageLayout(
    pageNumber: pageNumber,
    juz: 26,
    primarySurahNumber: 47,
    primarySurahNameAr: 'مُحَمَّد',
    lines: lines,
    diffWordsCount: withDiffs ? lineCount : 0,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    Future<void> loadFont(String family, String path) async {
      final bytes = File(path).readAsBytesSync();
      final loader = FontLoader(family)
        ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await loader.load();
    }

    await loadFont(
      RiwayahCatalog.hafsFontFamily,
      'assets/fonts/kfgqpc_hafs_v18.ttf',
    );
    await loadFont(
      RiwayahCatalog.shubahFontFamily,
      'assets/fonts/kfgqpc_shouba_v8.ttf',
    );
  });

  group('Mushaf15LinePage.computeUniformPageMetrics', () {
    test('tall phone produces comfortable uniform fontSize and scaleY in (1.0, 1.15]', () {
      final layout = _buildDensePage(pageNumber: 901, withDiffs: true);

      final withoutDiffs = Mushaf15LinePage.computeUniformPageMetrics(
        layout: layout,
        activeRiwayah: QiraahRiwayah.hafsAsim,
        activeFont: RiwayahCatalog.hafsFontFamily,
        showDiffs: false,
        lineMaxWidth: 346,
        frameMaxHeight: 676,
        isOpeningPage: false,
      );
      final withDiffs = Mushaf15LinePage.computeUniformPageMetrics(
        layout: layout,
        activeRiwayah: QiraahRiwayah.hafsAsim,
        activeFont: RiwayahCatalog.hafsFontFamily,
        showDiffs: true,
        lineMaxWidth: 346,
        frameMaxHeight: 676,
        isOpeningPage: false,
      );

      expect(withoutDiffs.fontSize, greaterThan(16.0));
      expect(withoutDiffs.fontSize, lessThanOrEqualTo(28.0));
      expect(withoutDiffs.scaleY, greaterThan(1.0));
      expect(withoutDiffs.scaleY, lessThanOrEqualTo(1.15));
      expect(withDiffs.fontSize, lessThanOrEqualTo(withoutDiffs.fontSize));
      expect(withDiffs.scaleY, inInclusiveRange(1.0, 1.15));
    });

    test('compact height bounds fontSize safely and keeps scaleY at 1.0', () {
      final layout = _buildDensePage(pageNumber: 902);

      final metrics = Mushaf15LinePage.computeUniformPageMetrics(
        layout: layout,
        activeRiwayah: QiraahRiwayah.shubahAsim,
        activeFont: RiwayahCatalog.shubahFontFamily,
        showDiffs: false,
        lineMaxWidth: 346,
        frameMaxHeight: 520,
        isOpeningPage: false,
      );

      final expectedHeightFit = (520 / 15) / 1.78;
      expect(metrics.fontSize, lessThanOrEqualTo(expectedHeightFit + 1e-6));
      expect(metrics.scaleY, equals(1.0));
    });

    test('opening page keeps scaleY at 1.0 and fontSize within [18.0, 27.0]', () {
      final layout = _buildDensePage(pageNumber: 1, lineCount: 7);

      final metrics = Mushaf15LinePage.computeUniformPageMetrics(
        layout: layout,
        activeRiwayah: QiraahRiwayah.hafsAsim,
        activeFont: RiwayahCatalog.hafsFontFamily,
        showDiffs: false,
        lineMaxWidth: 332,
        frameMaxHeight: 640,
        isOpeningPage: true,
      );

      expect(metrics.scaleY, equals(1.0));
      expect(metrics.fontSize, inInclusiveRange(18.0, 27.0));
    });

    test('wider available line width increases or preserves fontSize at cap', () {
      final layout = _buildDensePage(pageNumber: 903);

      final narrow = Mushaf15LinePage.computeUniformPageMetrics(
        layout: layout,
        activeRiwayah: QiraahRiwayah.hafsAsim,
        activeFont: RiwayahCatalog.hafsFontFamily,
        showDiffs: false,
        lineMaxWidth: 300,
        frameMaxHeight: 720,
        isOpeningPage: false,
      );
      final wide = Mushaf15LinePage.computeUniformPageMetrics(
        layout: layout,
        activeRiwayah: QiraahRiwayah.hafsAsim,
        activeFont: RiwayahCatalog.hafsFontFamily,
        showDiffs: false,
        lineMaxWidth: 360,
        frameMaxHeight: 720,
        isOpeningPage: false,
      );

      expect(wide.fontSize, greaterThanOrEqualTo(narrow.fontSize));
      expect(wide.fontSize, lessThanOrEqualTo(28.0));
    });
  });
}
