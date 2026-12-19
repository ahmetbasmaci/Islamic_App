import '../../../quran/domain/entities/qiraah_riwayah.dart';
import '../../domain/entities/qiraat_guide_entities.dart';

abstract class IQiraatRulesDataSource {
  List<QariPair> getQariPairs();
  List<QiraatPrincipleRule> getPrinciplesForQari(String qariId);
}

class QiraatRulesLocalDataSource implements IQiraatRulesDataSource {
  static const List<QariPair> _qariPairs = [
    QariPair(
      id: 'asim',
      imamNameAr: 'الإمام عاصم الكوفي',
      cityAr: 'الكوفة',
      firstRawiAr: 'حفص عن عاصم',
      secondRawiAr: 'شعبة عن عاصم',
      primaryRiwayah: QiraahRiwayah.hafsAsim,
      secondaryRiwayah: QiraahRiwayah.shubahAsim,
      isAvailable: true,
    ),
    QariPair(
      id: 'nafi',
      imamNameAr: 'الإمام نافع المدني',
      cityAr: 'المدينة المنورة',
      firstRawiAr: 'قالون عن نافع',
      secondRawiAr: 'ورش عن نافع',
      isAvailable: false,
    ),
    QariPair(
      id: 'abu_amr',
      imamNameAr: 'الإمام أبو عمرو البصري',
      cityAr: 'البصرة',
      firstRawiAr: 'الدوري عن أبي عمرو',
      secondRawiAr: 'السوسي عن أبي عمرو',
      isAvailable: false,
    ),
    QariPair(
      id: 'ibn_kathir',
      imamNameAr: 'الإمام ابن كثير المكي',
      cityAr: 'مكة المكرمة',
      firstRawiAr: 'البزي عن ابن كثير',
      secondRawiAr: 'قنبل عن ابن كثير',
      isAvailable: false,
    ),
  ];

  static const List<QiraatPrincipleRule> _asimShubahPrinciples = [
    QiraatPrincipleRule(
      id: 'sakt',
      titleAr: 'ترك السكتات الأربع',
      categoryAr: 'السكت',
      explanationAr:
          'لا يسكت شعبة في السكتات الأربع الواجبة عند حفص (عوجاً، مرقدنا، من راق، بل ران)، بل يصلها مع مراعاة الإدغام في (من راق) و(بل ران).',
      examples: [
        QiraatRuleExample(
          hafsWord: 'عِوَجَاۜ',
          shubahWord: 'عِوَجٗا',
          surahRefAr: 'الكهف ١',
          pageNumber: 293,
        ),
        QiraatRuleExample(
          hafsWord: 'بَلۡۜ رَانَ',
          shubahWord: 'بَل رَّانَ',
          surahRefAr: 'المطففين ١٤',
          pageNumber: 588,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'imalah',
      titleAr: 'الإمالة الكبرى في مواضع مخصوصة',
      categoryAr: 'الإمالة',
      explanationAr:
          'يُميل شعبة الألف نحو الياء إمالة كبرى في كلمات منها: (رَمَى، أَعْمَى [في موضعَي الإسراء]، هَارٍ، نَأَى، سُدًى، أَدْرَى، رَانَ، وحروف حي طهر في فواتح السور).',
      examples: [
        QiraatRuleExample(
          hafsWord: 'هَارٍ',
          shubahWord: 'هَارٖ',
          surahRefAr: 'التوبة ١٠٩',
          pageNumber: 204,
        ),
        QiraatRuleExample(
          hafsWord: 'رَمَىٰ',
          shubahWord: 'رَمَىٰ',
          surahRefAr: 'الأنفال ١٧',
          pageNumber: 178,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'idgham_dhal_ta',
      titleAr: 'إدغام الذال في التاء (اتخذتم / أخذتم)',
      categoryAr: 'الإدغام',
      explanationAr:
          'يُدغم شعبة الذال الساكنة في التاء إدغاماً كاملاً فتُنطق تاءً مشدّدة في كل تصاريف (اتّخذتم، أخذتم، أخذتُ)، بينما يُظهرها حفص.',
      examples: [
        QiraatRuleExample(
          hafsWord: 'ٱتَّخَذۡتُمُ',
          shubahWord: 'ٱتَّخَذتُّمُ',
          surahRefAr: 'البقرة ٥١',
          pageNumber: 8,
        ),
        QiraatRuleExample(
          hafsWord: 'أَتَّخَذۡتُمۡ',
          shubahWord: 'أَتَّخَذتُّمۡ',
          surahRefAr: 'البقرة ٨٠',
          pageNumber: 12,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'hamz_huzu_kufu',
      titleAr: 'إثبات الهمز في (هُزُؤاً) و(كُفْؤاً)',
      categoryAr: 'الهمز',
      explanationAr:
          'يقرأ شعبة بإثبات الهمزة بدل الواو في (هُزُؤاً) أينما وردت، وفي (كُفْؤاً) مع إسكان الفاء، بينما يبدلها حفص واواً.',
      examples: [
        QiraatRuleExample(
          hafsWord: 'هُزُوٗا',
          shubahWord: 'هُزُؤٗا',
          surahRefAr: 'البقرة ٦٧',
          pageNumber: 10,
        ),
        QiraatRuleExample(
          hafsWord: 'كُفُوًا',
          shubahWord: 'كُفۡؤًا',
          surahRefAr: 'الإخلاص ٤',
          pageNumber: 604,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'kasr_buyut_uyun',
      titleAr: 'كسر المضموم في (بِيُوت، عِيُون، غِيُوب، شِيُوخ، جِيُوب)',
      categoryAr: 'الكلمات المطّردة',
      explanationAr:
          'يقرأ شعبة بكسر الحرف الأول في كلمات (بِيُوت، عِيُون، غِيُوب، شِيُوخ، جِيُوب) حيثما وقعت في القرآن، ويقرؤها حفص بالضم.',
      examples: [
        QiraatRuleExample(
          hafsWord: 'ٱلۡبُيُوتَ',
          shubahWord: 'ٱلۡبِيُوتَ',
          surahRefAr: 'البقرة ١٨٩',
          pageNumber: 29,
        ),
        QiraatRuleExample(
          hafsWord: 'وَعُيُونٍ',
          shubahWord: 'وَعِيُونٖ',
          surahRefAr: 'الحجر ٤٥',
          pageNumber: 264,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'rudwan_khutwat',
      titleAr: 'ضم الراء في (رُضْوَان) وإسكان الطاء في (خُطْوَات)',
      categoryAr: 'الكلمات المطّردة',
      explanationAr:
          'يقرأ شعبة (رُضْوَان) بضم الراء في كل القرآن (إلا موضع المائدة ١٦)، ويقرأ (خُطْوَات) بإسكان الطاء حيثما وردت.',
      examples: [
        QiraatRuleExample(
          hafsWord: 'خُطُوَٰتِ',
          shubahWord: 'خُطۡوَٰتِ',
          surahRefAr: 'البقرة ١٦٨',
          pageNumber: 25,
        ),
        QiraatRuleExample(
          hafsWord: 'وَرِضۡوَٰنٌ',
          shubahWord: 'وَرُضۡوَٰنٞ',
          surahRefAr: 'آل عمران ١٥',
          pageNumber: 51,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'ya_idafah',
      titleAr: 'ياءات الإضافة (الفتح والإسكان)',
      categoryAr: 'ياءات الإضافة',
      explanationAr:
          'يخالف شعبة حفصاً في عدد من ياءات الإضافة؛ فيسكن بعض ما فتحه حفص (مثل: مَعِيَ، وَجْهِيَ، بَيْتِيَ)، ويفتح ما أسكنه حفص (مثل: عَهْدِيَ الظالمين).',
      examples: [
        QiraatRuleExample(
          hafsWord: 'عَهۡدِي',
          shubahWord: 'عَهۡدِيَ',
          surahRefAr: 'البقرة ١٢٤',
          pageNumber: 19,
        ),
        QiraatRuleExample(
          hafsWord: 'بَيۡتِيَ',
          shubahWord: 'بَيۡتِي',
          surahRefAr: 'البقرة ١٢٥',
          pageNumber: 19,
        ),
      ],
    ),
    QiraatPrincipleRule(
      id: 'ladunhu',
      titleAr: 'الإشمام في (مِن لَّدْنِه)',
      categoryAr: 'الفرش المخصوص',
      explanationAr:
          'يقرأ شعبة (لَدْنِه) في سورة الكهف بإسكان الدال مع إشمامها الضم وكسر النون والهاء وصلتها بياء، بينما يقرؤها حفص (لَدُنْهُ) بضم الدال والنون.',
      examples: [
        QiraatRuleExample(
          hafsWord: 'لَّدُنۡهُ',
          shubahWord: 'لَّدۡنِهِ',
          surahRefAr: 'الكهف ٢',
          pageNumber: 293,
        ),
      ],
    ),
  ];

  @override
  List<QariPair> getQariPairs() => _qariPairs;

  @override
  List<QiraatPrincipleRule> getPrinciplesForQari(String qariId) {
    if (qariId == 'asim') return _asimShubahPrinciples;
    return const [];
  }
}
