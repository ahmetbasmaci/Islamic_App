import '../../../../config/local/l10n.dart';
import '../../../quran/domain/entities/qiraah_riwayah.dart';
import '../../domain/entities/qiraat_guide_entities.dart';

abstract class IQiraatRulesDataSource {
  List<QariPair> getQariPairs();
  List<QiraatPrincipleRule> getPrinciplesForQari(String qariId);
}

class QiraatRulesLocalDataSource implements IQiraatRulesDataSource {
  static String _imamAsim(AppStrings s) => s.qiraatImamAsim;
  static String _cityKufa(AppStrings s) => s.qiraatCityKufa;
  static String _rawiHafs(AppStrings s) => s.qiraatRawiHafs;
  static String _rawiShubah(AppStrings s) => s.qiraatRawiShubah;

  static String _imamNafi(AppStrings s) => s.qiraatImamNafi;
  static String _cityMadinah(AppStrings s) => s.qiraatCityMadinah;
  static String _rawiQalun(AppStrings s) => s.qiraatRawiQalun;
  static String _rawiWarsh(AppStrings s) => s.qiraatRawiWarsh;

  static String _imamAbuAmr(AppStrings s) => s.qiraatImamAbuAmr;
  static String _cityBasra(AppStrings s) => s.qiraatCityBasra;
  static String _rawiDuri(AppStrings s) => s.qiraatRawiDuriAbuAmr;
  static String _rawiSusi(AppStrings s) => s.qiraatRawiSusiAbuAmr;

  static String _imamIbnKathir(AppStrings s) => s.qiraatImamIbnKathir;
  static String _cityMakkah(AppStrings s) => s.qiraatCityMakkah;
  static String _rawiBazzi(AppStrings s) => s.qiraatRawiBazzi;
  static String _rawiQunbul(AppStrings s) => s.qiraatRawiQunbul;

  static String _catSakt(AppStrings s) => s.qiraatCategorySakt;
  static String _catImalah(AppStrings s) => s.qiraatCategoryImalah;
  static String _catIdgham(AppStrings s) => s.qiraatCategoryIdgham;
  static String _catHamz(AppStrings s) => s.qiraatCategoryHamz;
  static String _catConsistentWords(AppStrings s) => s.qiraatCategoryConsistentWords;
  static String _catYaIdafah(AppStrings s) => s.qiraatCategoryYaIdafah;
  static String _catSpecialFarsh(AppStrings s) => s.qiraatCategorySpecialFarsh;

  static String _ruleSaktTitle(AppStrings s) => s.qiraatRuleSaktTitle;
  static String _ruleSaktExplanation(AppStrings s) => s.qiraatRuleSaktExplanation;
  static String _ruleImalahTitle(AppStrings s) => s.qiraatRuleImalahTitle;
  static String _ruleImalahExplanation(AppStrings s) => s.qiraatRuleImalahExplanation;
  static String _ruleIdghamTitle(AppStrings s) => s.qiraatRuleIdghamDhalTaTitle;
  static String _ruleIdghamExplanation(AppStrings s) => s.qiraatRuleIdghamDhalTaExplanation;
  static String _ruleHamzTitle(AppStrings s) => s.qiraatRuleHamzHuzuKufuTitle;
  static String _ruleHamzExplanation(AppStrings s) => s.qiraatRuleHamzHuzuKufuExplanation;
  static String _ruleKasrTitle(AppStrings s) => s.qiraatRuleKasrBuyutUyunTitle;
  static String _ruleKasrExplanation(AppStrings s) => s.qiraatRuleKasrBuyutUyunExplanation;
  static String _ruleRudwanTitle(AppStrings s) => s.qiraatRuleRudwanKhutwatTitle;
  static String _ruleRudwanExplanation(AppStrings s) => s.qiraatRuleRudwanKhutwatExplanation;
  static String _ruleYaIdafahTitle(AppStrings s) => s.qiraatRuleYaIdafahTitle;
  static String _ruleYaIdafahExplanation(AppStrings s) => s.qiraatRuleYaIdafahExplanation;
  static String _ruleLadunhuTitle(AppStrings s) => s.qiraatRuleLadunhuTitle;
  static String _ruleLadunhuExplanation(AppStrings s) => s.qiraatRuleLadunhuExplanation;

  static String _surahAlKahf(AppStrings s) => s.qiraatSurahAlKahf;
  static String _surahAlMutaffifin(AppStrings s) => s.qiraatSurahAlMutaffifin;
  static String _surahAtTawbah(AppStrings s) => s.qiraatSurahAtTawbah;
  static String _surahAlAnfal(AppStrings s) => s.qiraatSurahAlAnfal;
  static String _surahAlBaqarah(AppStrings s) => s.qiraatSurahAlBaqarah;
  static String _surahAlIkhlas(AppStrings s) => s.qiraatSurahAlIkhlas;
  static String _surahAlHijr(AppStrings s) => s.qiraatSurahAlHijr;
  static String _surahAalImran(AppStrings s) => s.qiraatSurahAalImran;

  static const List<QariPair> _qariPairs = [
    QariPair(
      id: 'asim',
      resolveImamName: _imamAsim,
      resolveCity: _cityKufa,
      resolveFirstRawi: _rawiHafs,
      resolveSecondRawi: _rawiShubah,
      primaryRiwayah: QiraahRiwayah.hafsAsim,
      secondaryRiwayah: QiraahRiwayah.shubahAsim,
      isAvailable: true,
    ),
    QariPair(
      id: 'nafi',
      resolveImamName: _imamNafi,
      resolveCity: _cityMadinah,
      resolveFirstRawi: _rawiQalun,
      resolveSecondRawi: _rawiWarsh,
      primaryRiwayah: QiraahRiwayah.warshNafi,
      secondaryRiwayah: QiraahRiwayah.qalunNafi,
      isAvailable: true,
    ),
    QariPair(
      id: 'abu_amr',
      resolveImamName: _imamAbuAmr,
      resolveCity: _cityBasra,
      resolveFirstRawi: _rawiDuri,
      resolveSecondRawi: _rawiSusi,
      isAvailable: false,
    ),
    QariPair(
      id: 'ibn_kathir',
      resolveImamName: _imamIbnKathir,
      resolveCity: _cityMakkah,
      resolveFirstRawi: _rawiBazzi,
      resolveSecondRawi: _rawiQunbul,
      isAvailable: false,
    ),
  ];

  static const List<QiraatPrincipleRule> _asimShubahPrinciples = [
    QiraatPrincipleRule(
      id: 'sakt',
      resolveTitle: _ruleSaktTitle,
      resolveCategory: _catSakt,
      resolveExplanation: _ruleSaktExplanation,
      examples: [
        QiraatRuleExample(
          hafsWord: 'عِوَجَاۜ',
          shubahWord: 'عِوَجٗا',
          resolveSurahName: _surahAlKahf,
          ayahNumber: 1,
          pageNumber: 293,
        ),
        QiraatRuleExample(
          hafsWord: 'بَلۡۜ رَانَ',
          shubahWord: 'بَل رَّانَ',
          resolveSurahName: _surahAlMutaffifin,
          ayahNumber: 14,
          pageNumber: 588,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'imalah',
      resolveTitle: _ruleImalahTitle,
      resolveCategory: _catImalah,
      resolveExplanation: _ruleImalahExplanation,
      examples: [
        QiraatRuleExample(
          hafsWord: 'هَارٍ',
          shubahWord: 'هَارٖ',
          resolveSurahName: _surahAtTawbah,
          ayahNumber: 109,
          pageNumber: 204,
        ),
        QiraatRuleExample(
          hafsWord: 'رَمَىٰ',
          shubahWord: 'رَمَىٰ',
          resolveSurahName: _surahAlAnfal,
          ayahNumber: 17,
          pageNumber: 178,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'idgham_dhal_ta',
      resolveTitle: _ruleIdghamTitle,
      resolveCategory: _catIdgham,
      resolveExplanation: _ruleIdghamExplanation,
      examples: [
        QiraatRuleExample(
          hafsWord: 'ٱتَّخَذۡتُمُ',
          shubahWord: 'ٱتَّخَذتُّمُ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 51,
          pageNumber: 8,
        ),
        QiraatRuleExample(
          hafsWord: 'أَتَّخَذۡتُمۡ',
          shubahWord: 'أَتَّخَذتُّمۡ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 80,
          pageNumber: 12,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'hamz_huzu_kufu',
      resolveTitle: _ruleHamzTitle,
      resolveCategory: _catHamz,
      resolveExplanation: _ruleHamzExplanation,
      examples: [
        QiraatRuleExample(
          hafsWord: 'هُزُوٗا',
          shubahWord: 'هُزُؤٗا',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 67,
          pageNumber: 10,
        ),
        QiraatRuleExample(
          hafsWord: 'كُفُوًا',
          shubahWord: 'كُفۡؤًا',
          resolveSurahName: _surahAlIkhlas,
          ayahNumber: 4,
          pageNumber: 604,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'kasr_buyut_uyun',
      resolveTitle: _ruleKasrTitle,
      resolveCategory: _catConsistentWords,
      resolveExplanation: _ruleKasrExplanation,
      examples: [
        QiraatRuleExample(
          hafsWord: 'ٱلۡبُيُوتَ',
          shubahWord: 'ٱلۡبِيُوتَ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 189,
          pageNumber: 29,
        ),
        QiraatRuleExample(
          hafsWord: 'وَعُيُونٍ',
          shubahWord: 'وَعِيُونٖ',
          resolveSurahName: _surahAlHijr,
          ayahNumber: 45,
          pageNumber: 264,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'rudwan_khutwat',
      resolveTitle: _ruleRudwanTitle,
      resolveCategory: _catConsistentWords,
      resolveExplanation: _ruleRudwanExplanation,
      examples: [
        QiraatRuleExample(
          hafsWord: 'خُطُوَٰتِ',
          shubahWord: 'خُطۡوَٰتِ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 168,
          pageNumber: 25,
        ),
        QiraatRuleExample(
          hafsWord: 'وَرِضۡوَٰنٌ',
          shubahWord: 'وَرُضۡوَٰنٞ',
          resolveSurahName: _surahAalImran,
          ayahNumber: 15,
          pageNumber: 51,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'ya_idafah',
      resolveTitle: _ruleYaIdafahTitle,
      resolveCategory: _catYaIdafah,
      resolveExplanation: _ruleYaIdafahExplanation,
      examples: [
        QiraatRuleExample(
          hafsWord: 'عَهۡدِي',
          shubahWord: 'عَهۡدِيَ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 124,
          pageNumber: 19,
        ),
        QiraatRuleExample(
          hafsWord: 'بَيۡتِيَ',
          shubahWord: 'بَيۡتِي',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 125,
          pageNumber: 19,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'ladunhu',
      resolveTitle: _ruleLadunhuTitle,
      resolveCategory: _catSpecialFarsh,
      resolveExplanation: _ruleLadunhuExplanation,
      examples: [
        QiraatRuleExample(
          hafsWord: 'لَّدُنۡهُ',
          shubahWord: 'لَّدۡنِهِ',
          resolveSurahName: _surahAlKahf,
          ayahNumber: 2,
          pageNumber: 293,
        ),
      ],
    ),
  ];

  static String _nafiBadalTitle(AppStrings s) => s.qiraatRuleNafiBadalTitle;
  static String _nafiBadalExp(AppStrings s) => s.qiraatRuleNafiBadalExp;
  static String _nafiNaqlTitle(AppStrings s) => s.qiraatRuleNafiNaqlTitle;
  static String _nafiNaqlExp(AppStrings s) => s.qiraatRuleNafiNaqlExp;
  static String _nafiMeemTitle(AppStrings s) => s.qiraatRuleNafiMeemTitle;
  static String _nafiMeemExp(AppStrings s) => s.qiraatRuleNafiMeemExp;
  static String _nafiIbdalTitle(AppStrings s) => s.qiraatRuleNafiIbdalTitle;
  static String _nafiIbdalExp(AppStrings s) => s.qiraatRuleNafiIbdalExp;
  static String _nafiTaqleelTitle(AppStrings s) => s.qiraatRuleNafiTaqleelTitle;
  static String _nafiTaqleelExp(AppStrings s) => s.qiraatRuleNafiTaqleelExp;

  static const List<QiraatPrincipleRule> _nafiPrinciples = [
    QiraatPrincipleRule(
      id: 'nafi_badal',
      resolveTitle: _nafiBadalTitle,
      resolveCategory: _catHamz,
      resolveExplanation: _nafiBadalExp,
      examples: [
        QiraatRuleExample(
          hafsWord: 'اٰمَنَ',
          shubahWord: 'ءَامَنَ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 62,
          pageNumber: 9,
        ),
        QiraatRuleExample(
          hafsWord: 'اٰتَيْنَا',
          shubahWord: 'ءَاتَيْنَا',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 63,
          pageNumber: 10,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'nafi_naql',
      resolveTitle: _nafiNaqlTitle,
      resolveCategory: _catHamz,
      resolveExplanation: _nafiNaqlExp,
      examples: [
        QiraatRuleExample(
          hafsWord: 'اِ۬لَاخِرِ',
          shubahWord: 'اِ۬لْأٓخِرِ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 8,
          pageNumber: 3,
        ),
        QiraatRuleExample(
          hafsWord: 'اِ۬لَارْضِ',
          shubahWord: 'اِ۬لْأَرْضِ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 11,
          pageNumber: 3,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'nafi_meem',
      resolveTitle: _nafiMeemTitle,
      resolveCategory: _catConsistentWords,
      resolveExplanation: _nafiMeemExp,
      examples: [
        QiraatRuleExample(
          hafsWord: 'عَلَيْهِمُۥٓ',
          shubahWord: 'عَلَيْهِمْ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 6,
          pageNumber: 3,
        ),
        QiraatRuleExample(
          hafsWord: 'لَهُمُۥٓ',
          shubahWord: 'لَهُمْ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 11,
          pageNumber: 3,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'nafi_ibdal',
      resolveTitle: _nafiIbdalTitle,
      resolveCategory: _catHamz,
      resolveExplanation: _nafiIbdalExp,
      examples: [
        QiraatRuleExample(
          hafsWord: 'يُومِنُونَ',
          shubahWord: 'يُؤْمِنُونَ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 3,
          pageNumber: 2,
        ),
        QiraatRuleExample(
          hafsWord: 'بِمُومِنِينَ',
          shubahWord: 'بِمُؤْمِنِينَ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 8,
          pageNumber: 3,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'nafi_taqleel',
      resolveTitle: _nafiTaqleelTitle,
      resolveCategory: _catImalah,
      resolveExplanation: _nafiTaqleelExp,
      examples: [
        QiraatRuleExample(
          hafsWord: 'أَبْصٰ۪رِهِمْ',
          shubahWord: 'أَبْصَٰرِهِمْ',
          resolveSurahName: _surahAlBaqarah,
          ayahNumber: 7,
          pageNumber: 3,
        ),
      ],
    ),
  ];

  @override
  List<QariPair> getQariPairs() => _qariPairs;

  @override
  List<QiraatPrincipleRule> getPrinciplesForQari(String qariId) {
    if (qariId == 'asim') return _asimShubahPrinciples;
    if (qariId == 'nafi') return _nafiPrinciples;
    return const [];
  }
}
