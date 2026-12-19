import '../../config/local/l10n.dart';

/// Pure-Dart offline Hijri calendar engine (Kuwaiti tabular algorithm) with
/// bidirectional Gregorian conversion, Islamic occasions, and White Days
/// (الأيام البيض: 13, 14, 15 Hijri) fasting reminder schedule calculation.
class HijriDate {
  final int year;
  final int month;
  final int day;

  const HijriDate({
    required this.year,
    required this.month,
    required this.day,
  });

  bool get isWhiteDay => day == 13 || day == 14 || day == 15;

  String get monthNameAr => HijriCalendarService.monthNamesAr[(month - 1).clamp(0, 11)];

  String monthName({String localeCode = 'ar', AppStrings? strings}) =>
      HijriCalendarService.monthName(month, localeCode: localeCode, strings: strings);

  @override
  bool operator ==(Object other) =>
      other is HijriDate && year == other.year && month == other.month && day == other.day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => '$day $monthNameAr $year هـ';
}

enum IslamicOccasionId {
  newYear,
  tasua,
  ashura,
  midShaban,
  ramadanStart,
  nightOfQadr,
  eidFitr,
  arafah,
  eidAdha,
}

class IslamicOccasion {
  final IslamicOccasionId id;
  final int hijriMonth;
  final int hijriDay;
  final String titleAr;
  final String subtitleAr;

  const IslamicOccasion({
    required this.id,
    required this.hijriMonth,
    required this.hijriDay,
    required this.titleAr,
    required this.subtitleAr,
  });

  String localizedTitle(AppStrings? strings) {
    if (strings == null) return titleAr;
    switch (id) {
      case IslamicOccasionId.newYear:
        return strings.prayerOccasionNewYearTitle;
      case IslamicOccasionId.tasua:
        return strings.prayerOccasionTasuaTitle;
      case IslamicOccasionId.ashura:
        return strings.prayerOccasionAshuraTitle;
      case IslamicOccasionId.midShaban:
        return strings.prayerOccasionMidShabanTitle;
      case IslamicOccasionId.ramadanStart:
        return strings.prayerOccasionRamadanStartTitle;
      case IslamicOccasionId.nightOfQadr:
        return strings.prayerOccasionQadrTitle;
      case IslamicOccasionId.eidFitr:
        return strings.prayerOccasionEidFitrTitle;
      case IslamicOccasionId.arafah:
        return strings.prayerOccasionArafahTitle;
      case IslamicOccasionId.eidAdha:
        return strings.prayerOccasionEidAdhaTitle;
    }
  }

  String localizedSubtitle(AppStrings? strings) {
    if (strings == null) return subtitleAr;
    switch (id) {
      case IslamicOccasionId.newYear:
        return strings.prayerOccasionNewYearSubtitle;
      case IslamicOccasionId.tasua:
        return strings.prayerOccasionTasuaSubtitle;
      case IslamicOccasionId.ashura:
        return strings.prayerOccasionAshuraSubtitle;
      case IslamicOccasionId.midShaban:
        return strings.prayerOccasionMidShabanSubtitle;
      case IslamicOccasionId.ramadanStart:
        return strings.prayerOccasionRamadanStartSubtitle;
      case IslamicOccasionId.nightOfQadr:
        return strings.prayerOccasionQadrSubtitle;
      case IslamicOccasionId.eidFitr:
        return strings.prayerOccasionEidFitrSubtitle;
      case IslamicOccasionId.arafah:
        return strings.prayerOccasionArafahSubtitle;
      case IslamicOccasionId.eidAdha:
        return strings.prayerOccasionEidAdhaSubtitle;
    }
  }
}

class HijriCalendarService {
  HijriCalendarService._();

  static const List<String> monthNamesAr = [
    'محرّم',
    'صفر',
    'ربيع الأول',
    'ربيع الآخر',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوّال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  static const List<String> monthNamesEn = [
    'Muharram',
    'Safar',
    "Rabi' al-Awwal",
    "Rabi' al-Thani",
    'Jumada al-Ula',
    'Jumada al-Akhirah',
    'Rajab',
    "Sha'ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qa'dah",
    'Dhu al-Hijjah',
  ];

  static const List<String> monthNamesTr = [
    'Muharrem',
    'Safer',
    'Rebiülevvel',
    'Rebiülahir',
    'Cemaziyelevvel',
    'Cemaziyelahir',
    'Recep',
    'Şaban',
    'Ramazan',
    'Şevval',
    'Zilkade',
    'Zilhicce',
  ];

  static const List<String> weekdayShortAr = [
    'أحد',
    'إثنين',
    'ثلاثاء',
    'أربعاء',
    'خميس',
    'جمعة',
    'سبت',
  ];

  static const List<String> weekdayShortEn = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  static const List<String> weekdayShortTr = [
    'Paz',
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
  ];

  static List<String> monthNames({String localeCode = 'ar', AppStrings? strings}) {
    if (strings != null) {
      return [
        strings.prayerHijriMonth1,
        strings.prayerHijriMonth2,
        strings.prayerHijriMonth3,
        strings.prayerHijriMonth4,
        strings.prayerHijriMonth5,
        strings.prayerHijriMonth6,
        strings.prayerHijriMonth7,
        strings.prayerHijriMonth8,
        strings.prayerHijriMonth9,
        strings.prayerHijriMonth10,
        strings.prayerHijriMonth11,
        strings.prayerHijriMonth12,
      ];
    }
    switch (localeCode) {
      case 'tr':
        return monthNamesTr;
      case 'en':
        return monthNamesEn;
      default:
        return monthNamesAr;
    }
  }

  static String monthName(int month, {String localeCode = 'ar', AppStrings? strings}) {
    final names = monthNames(localeCode: localeCode, strings: strings);
    return names[(month - 1).clamp(0, 11)];
  }

  static List<String> weekdayShortLabels({String localeCode = 'ar', AppStrings? strings}) {
    if (strings != null) {
      return [
        strings.prayerWeekdayShortSun,
        strings.prayerWeekdayShortMon,
        strings.prayerWeekdayShortTue,
        strings.prayerWeekdayShortWed,
        strings.prayerWeekdayShortThu,
        strings.prayerWeekdayShortFri,
        strings.prayerWeekdayShortSat,
      ];
    }
    switch (localeCode) {
      case 'tr':
        return weekdayShortTr;
      case 'en':
        return weekdayShortEn;
      default:
        return weekdayShortAr;
    }
  }

  static List<String> gregorianMonthNames(AppStrings strings) => [
        strings.prayerGregMonthJan,
        strings.prayerGregMonthFeb,
        strings.prayerGregMonthMar,
        strings.prayerGregMonthApr,
        strings.prayerGregMonthMay,
        strings.prayerGregMonthJun,
        strings.prayerGregMonthJul,
        strings.prayerGregMonthAug,
        strings.prayerGregMonthSep,
        strings.prayerGregMonthOct,
        strings.prayerGregMonthNov,
        strings.prayerGregMonthDec,
      ];

  static const List<IslamicOccasion> occasions = [
    IslamicOccasion(
      id: IslamicOccasionId.newYear,
      hijriMonth: 1,
      hijriDay: 1,
      titleAr: 'رأس السنة الهجرية',
      subtitleAr: 'بداية العام الهجري الجديد',
    ),
    IslamicOccasion(
      id: IslamicOccasionId.tasua,
      hijriMonth: 1,
      hijriDay: 9,
      titleAr: 'يوم تاسوعاء',
      subtitleAr: 'يُستحب صيامه مع عاشوراء',
    ),
    IslamicOccasion(
      id: IslamicOccasionId.ashura,
      hijriMonth: 1,
      hijriDay: 10,
      titleAr: 'يوم عاشوراء',
      subtitleAr: 'صيامه يكفّر السنة الماضية',
    ),
    IslamicOccasion(
      id: IslamicOccasionId.midShaban,
      hijriMonth: 8,
      hijriDay: 15,
      titleAr: 'ليلة النصف من شعبان',
      subtitleAr: 'ثالث الأيام البيض في شعبان',
    ),
    IslamicOccasion(
      id: IslamicOccasionId.ramadanStart,
      hijriMonth: 9,
      hijriDay: 1,
      titleAr: 'بداية شهر رمضان المبارك',
      subtitleAr: 'شهر الصيام والقرآن',
    ),
    IslamicOccasion(
      id: IslamicOccasionId.nightOfQadr,
      hijriMonth: 9,
      hijriDay: 27,
      titleAr: 'ليلة ٢٧ رمضان (أرجى ليالي القدر)',
      subtitleAr: 'خير من ألف شهر',
    ),
    IslamicOccasion(
      id: IslamicOccasionId.eidFitr,
      hijriMonth: 10,
      hijriDay: 1,
      titleAr: 'عيد الفطر المبارك',
      subtitleAr: 'تقبّل الله طاعاتكم',
    ),
    IslamicOccasion(
      id: IslamicOccasionId.arafah,
      hijriMonth: 12,
      hijriDay: 9,
      titleAr: 'يوم عرفة',
      subtitleAr: 'صيامه يكفّر سنتين لغير الحاج',
    ),
    IslamicOccasion(
      id: IslamicOccasionId.eidAdha,
      hijriMonth: 12,
      hijriDay: 10,
      titleAr: 'عيد الأضحى المبارك',
      subtitleAr: 'أيام التشريق والتكبير',
    ),
  ];

  /// Converts a Gregorian [DateTime] into a [HijriDate] using the standard
  /// Kuwaiti tabular Julian Day algorithm (consistent with native Android PrayerBarService).
  static HijriDate gregorianToHijri(DateTime date) {
    final gYear = date.year;
    final gMonth = date.month;
    final gDay = date.day;

    final jd = ((1461 * (gYear + 4800 + ((gMonth - 14) ~/ 12))) ~/ 4) +
        ((367 * (gMonth - 2 - 12 * ((gMonth - 14) ~/ 12))) ~/ 12) -
        ((3 * ((gYear + 4900 + ((gMonth - 14) ~/ 12)) ~/ 100)) ~/ 4) +
        gDay -
        32075;

    var l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = (((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719)) +
        ((l ~/ 5670) * ((43 * l) ~/ 15238));
    l = l - (((30 - j) ~/ 15) * ((17719 * j) ~/ 50)) - ((j ~/ 16) * ((15238 * j) ~/ 43)) + 29;
    final month = (24 * l) ~/ 709;
    final day = l - (709 * month) ~/ 24;
    final year = 30 * n + j - 30;

    return HijriDate(
      year: year,
      month: month.clamp(1, 12),
      day: day.clamp(1, 30),
    );
  }

  /// Converts a [HijriDate] back into a Gregorian local [DateTime] (midnight).
  static DateTime hijriToGregorian(int hYear, int hMonth, int hDay) {
    final jd = ((11 * hYear + 3) ~/ 30) +
        354 * hYear +
        30 * hMonth -
        ((hMonth - 1) ~/ 2) +
        hDay +
        1948440 -
        385;

    var l = jd + 68569;
    final n = (4 * l) ~/ 146097;
    l = l - (146097 * n + 3) ~/ 4;
    final i = (4000 * (l + 1)) ~/ 1461001;
    l = l - (1461 * i) ~/ 4 + 31;
    final j = (80 * l) ~/ 2447;
    final day = l - (2447 * j) ~/ 80;
    l = j ~/ 11;
    final month = j + 2 - 12 * l;
    final year = 100 * (n - 49) + i + l;

    return DateTime(year, month, day);
  }

  /// Computes exact number of days (29 or 30) in the given Hijri month.
  static int daysInHijriMonth(int hYear, int hMonth) {
    final start = hijriToGregorian(hYear, hMonth, 1);
    final nextYear = hMonth == 12 ? hYear + 1 : hYear;
    final nextMonth = hMonth == 12 ? 1 : hMonth + 1;
    final nextStart = hijriToGregorian(nextYear, nextMonth, 1);
    final diff = nextStart.difference(start).inDays;
    return diff == 30 ? 30 : 29;
  }

  static List<IslamicOccasion> occasionsForMonth(int hMonth) {
    return occasions.where((o) => o.hijriMonth == hMonth).toList(growable: false);
  }

  static IslamicOccasion? occasionOn(int hMonth, int hDay) {
    for (final o in occasions) {
      if (o.hijriMonth == hMonth && o.hijriDay == hDay) return o;
    }
    return null;
  }

  /// Returns the next [count] evening reminder timestamps (on Hijri days 12, 13, 14
  /// at [hour]:[minute], i.e. the evening before each White Day 13, 14, 15)
  /// strictly after [from].
  static List<({DateTime fireAt, HijriDate fastingHijriDay})> upcomingWhiteDaysReminders(
    DateTime from, {
    int hour = 20,
    int minute = 0,
    int count = 3,
  }) {
    final results = <({DateTime fireAt, HijriDate fastingHijriDay})>[];
    final today = DateTime(from.year, from.month, from.day);

    for (int offset = 0; offset <= 70 && results.length < count; offset++) {
      final candidateDay = today.add(Duration(days: offset));
      final hijriTomorrow = gregorianToHijri(candidateDay.add(const Duration(days: 1)));
      if (!hijriTomorrow.isWhiteDay) continue;

      final fireAt = DateTime(
        candidateDay.year,
        candidateDay.month,
        candidateDay.day,
        hour,
        minute,
      );
      if (fireAt.isAfter(from)) {
        results.add((fireAt: fireAt, fastingHijriDay: hijriTomorrow));
      }
    }
    return results;
  }
}
