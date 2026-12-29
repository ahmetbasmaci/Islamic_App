import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';

class AppStorageKeys {
  AppStorageKeys._();
  static const String theme = 'theme';
  static const String locale = 'locale';
  static const String isFirstTime = 'isFirstTime';
  static const String lastOpendPagePath = 'lastOpendPagePath';
  static const String allAlarmParts = 'allAlarmParts';
  static const String pageIndex = 'pageIndex';
  static const String searchFilterList = 'searchFilterList';
  static const String quranFontSize = 'quranFontSize';
  static const String quranTafsserMode = 'quranTafsserMode';
  static const String selectedQuranReader = 'selectedQuranReader';
  static const String selectedReader = 'selectedReader';
  static const String markedPages = 'markedPages';
  static const String markedAyahs = 'markedAyahs';
  static const String selectedTafseerId = 'selectedTafseerId';
  static const String pageFrom = 'pageFrom';
  static const String pageTo = 'pageTo';
  static const String juzFrom = 'JuzFrom';
  static const String juzTo = 'JuzTo';
  static const String questionType = 'QuestionType';
  static const String answerType = 'AnswerType';
  static const String selectedRiwayah = 'selectedRiwayah';
  static const String compareRiwayah = 'compareRiwayah';
  static const String showQiraatDiffs = 'showQiraatDiffs';
  static const String mushafPaperTheme = 'mushafPaperTheme';
  static const String khatmahPlan = 'khatmahPlan';
  static const String onboardingV2Completed = 'onboardingV2Completed';
  static const String reviewTracking = 'reviewTracking';
  static const String lastKnownLatitude = 'lastKnownLatitude';
  static const String lastKnownLongitude = 'lastKnownLongitude';
  static const String prayerCalculationMethod = 'prayerCalculationMethod';
  static const String prayerMadhab = 'prayerMadhab';
  static const String prayerMinuteOffsets = 'prayerMinuteOffsets';
  static const String xiaomiAutostartConfirmed = 'xiaomiAutostartConfirmed';
  static const String selectedAdhanVoice = 'selectedAdhanVoice';
  static const String tasbihState = 'tasbihState';
  static const String quranPlaybackSpeed = 'quranPlaybackSpeed';
  static const String prayerAutoMuteSettings = 'prayerAutoMuteSettings';
  static const String shakeToSilenceEnabled = 'shakeToSilenceEnabled';
  static const String prayerOfflineCalendarCache = 'prayerOfflineCalendarCache';
  static const String manualPrayerCity = 'manualPrayerCity';
  static const String mushafLargeTextMode = 'mushafLargeTextMode';
  static String downloadedReaderSurah(int surahNumber, QuranReader reader) =>
      '${reader.translatedName}-${surahNumber.formated3}';
}
