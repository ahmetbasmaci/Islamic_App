import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../config/local/l10n.dart';
import '../../features/alarm/data/models/alarm_model.dart';
import '../../features/pray_times/data/models/current_day_pray_detailes_model.dart';
import '../../src/injection_container.dart';
import '../extentions/extentions.dart';
import '../helpers/navigator_helper.dart';
import '../helpers/printer_helper.dart';
import 'hijri_calendar_service.dart';
import 'device_power_helper.dart';
import 'native_adhan_engine.dart';
import 'prayer_auto_mute_config.dart';
import '../utils/app_router.dart';
import '../utils/enums/enums.dart';
import '../utils/resources/app_constants.dart';
import '../utils/resources/app_storage_keys.dart';

enum AdhanVoice {
  madina(
    storageKey: 'madina',
    rawName: 'adhan_madina',
    channelId: 'zad_almumin_adhan_v3_madina',
    titleAr: 'أذان المدينة المنورة',
    subtitleAr: 'المسجد النبوي الشريف',
  ),
  makkah(
    storageKey: 'makkah',
    rawName: 'adhan_makkah',
    channelId: 'zad_almumin_adhan_v3_makkah',
    titleAr: 'أذان مكة المكرمة',
    subtitleAr: 'المسجد الحرام',
  ),
  alafasy(
    storageKey: 'alafasy',
    rawName: 'adhan_alafasy',
    channelId: 'zad_almumin_adhan_v3_alafasy',
    titleAr: 'الشيخ مشاري العفاسي',
    subtitleAr: 'أذان عذب بصوت العفاسي',
  ),
  abdulbasit(
    storageKey: 'abdulbasit',
    rawName: 'adhan_abdulbasit',
    channelId: 'zad_almumin_adhan_v3_abdulbasit',
    titleAr: 'الشيخ عبد الباسط عبد الصمد',
    subtitleAr: 'أذان خاشع بصوت عبد الباسط',
  ),
  qatami(
    storageKey: 'qatami',
    rawName: 'adhan_qatami',
    channelId: 'zad_almumin_adhan_v3_qatami',
    titleAr: 'الشيخ ناصر القطامي',
    subtitleAr: 'أذان نديّ بصوت القطامي',
  );

  const AdhanVoice({
    required this.storageKey,
    required this.rawName,
    required this.channelId,
    required this.titleAr,
    required this.subtitleAr,
  });

  final String storageKey;
  final String rawName;
  final String channelId;
  final String titleAr;
  final String subtitleAr;

  String localizedTitle(AppStrings? strings) {
    if (strings == null) return titleAr;
    switch (this) {
      case AdhanVoice.madina:
        return strings.prayerVoiceMadinaTitle;
      case AdhanVoice.makkah:
        return strings.prayerVoiceMakkahTitle;
      case AdhanVoice.alafasy:
        return strings.prayerVoiceAlafasyTitle;
      case AdhanVoice.abdulbasit:
        return strings.prayerVoiceAbdulbasitTitle;
      case AdhanVoice.qatami:
        return strings.prayerVoiceQatamiTitle;
    }
  }

  String localizedSubtitle(AppStrings? strings) {
    if (strings == null) return subtitleAr;
    switch (this) {
      case AdhanVoice.madina:
        return strings.prayerVoiceMadinaSubtitle;
      case AdhanVoice.makkah:
        return strings.prayerVoiceMakkahSubtitle;
      case AdhanVoice.alafasy:
        return strings.prayerVoiceAlafasySubtitle;
      case AdhanVoice.abdulbasit:
        return strings.prayerVoiceAbdulbasitSubtitle;
      case AdhanVoice.qatami:
        return strings.prayerVoiceQatamiSubtitle;
    }
  }

  String titleFor(BuildContext context) => localizedTitle(AppStrings.of(context));

  String subtitleFor(BuildContext context) => localizedSubtitle(AppStrings.of(context));

  static AdhanVoice fromStorageKey(String? key) {
    return AdhanVoice.values.firstWhere(
      (v) => v.storageKey == key,
      orElse: () => AdhanVoice.makkah,
    );
  }
}

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) {
  if (response.actionId == 'stop_adhan' && response.id != null) {
    FlutterLocalNotificationsPlugin().cancel(response.id!);
  }
}

class NotificationPermissionStatus {
  const NotificationPermissionStatus({
    required this.notificationsGranted,
    required this.exactAlarmsGranted,
  });

  final bool notificationsGranted;
  final bool exactAlarmsGranted;

  bool get allGranted => notificationsGranted && exactAlarmsGranted;
}

abstract class INotificationScheduler {
  Future<void> init();
  Future<NotificationPermissionStatus> checkPermissions();
  Future<NotificationPermissionStatus> requestPermissions();
  Future<void> syncAlarm(AlarmModel alarmModel);
  Future<void> scheduleDailyPrayerAlarms(
    CurrentDayPrayDetailesModel dayModel, {
    Map<AlarmType, bool>? enabledMap,
  });
  Future<void> cancelAlarm(AlarmType alarmType);
  Future<void> showTestAdhanNotification();
  Future<void> scheduleTestAdhanInSeconds(int seconds);
  AdhanVoice getSelectedAdhanVoice();
  Future<void> setSelectedAdhanVoice(AdhanVoice voice);
  Future<void> syncAutoMuteForDay(CurrentDayPrayDetailesModel dayModel);
  Future<void> setShakeToSilenceEnabled(bool enabled);
  Future<bool> isShakeToSilenceEnabled();
}

class LocalNotificationScheduler implements INotificationScheduler {
  static const String _adhanChannelDesc = 'إشعارات مواقيت الصلاة بصوت الأذان المختار';
  static const String _reminderChannelId = 'zad_almumin_reminders_v4';
  static const String _reminderChannelName = 'أذكار وتنبيهات زاد المؤمن';
  static const String _reminderChannelDesc = 'تنبيهات الأذكار والورد اليومي وسورة الكهف والصيام';
  static const String _hadithChannelId = 'zad_almumin_hadith_v4';
  static const String _hadithChannelName = 'أحاديث الرسول ﷺ';
  static const String _hadithChannelDesc = 'إشعارات الأحاديث النبوية الشريفة بصوت التنبيه الخاص';
  static const String _azkarChannelId = 'zad_almumin_azkar_v4';
  static const String _azkarChannelName = 'أذكار متنوعة';
  static const String _azkarChannelDesc = 'تنبيهات الأذكار المتنوعة والتسبيح';
  static const List<String> _legacyChannelIds = [
    'zad_almumin_adhan_channel',
    'zad_almumin_adhan_v2',
    'zad_almumin_reminders_v2',
    'zad_almumin_reminders_v3',
    'zad_almumin_hadith_v3',
    'zad_almumin_azkar_v3',
    'zad_almumin_adhan_v3_madina',
    'zad_almumin_adhan_v3_makkah',
    'zad_almumin_adhan_v3_alafasy',
    'zad_almumin_adhan_v3_abdulbasit',
    'zad_almumin_adhan_v3_qatami',
  ];

  static const List<String> _authenticHadiths = [
    'قال رسول الله ﷺ: «خَيرُكم مَن تعلَّمَ القرآنَ وعلَّمَه» — رواه البخاري.',
    'قال رسول الله ﷺ: «كلمتانِ خفيفتانِ على اللسانِ، ثقيلتانِ في الميزانِ، حبيبتانِ إلى الرحمنِ: سبحانَ اللهِ وبحمدِه، سبحانَ اللهِ العظيمِ» — رواه البخاري.',
    'قال رسول الله ﷺ: «إنَّما الأعمالُ بالنيَّاتِ، وإنَّما لكلِّ امرئٍ ما نوى» — متفق عليه.',
    'قال رسول الله ﷺ: «لا يُؤمِنُ أحدُكم حتَّى يُحِبَّ لأخيه ما يُحِبُّ لنفسِه» — رواه البخاري.',
    'قال رسول الله ﷺ: «مَن كان يُؤمِنُ باللهِ واليومِ الآخِرِ فليَقُلْ خَيرًا أو ليَصمُتْ» — رواه البخاري.',
    'قال رسول الله ﷺ: «المُسلِمُ مَن سَلِمَ المُسلِمونَ مِن لِسانِه ويَدِه» — رواه البخاري.',
    'قال رسول الله ﷺ: «اتَّقوا النارَ ولو بشِقِّ تمرةٍ، فمَن لم يجدْ فبكلمةٍ طيِّبةٍ» — رواه البخاري.',
    'قال رسول الله ﷺ: «مَثَلُ الذي يذكُرُ ربَّه والذي لا يذكُرُ ربَّه، مَثَلُ الحَيِّ والمَيِّتِ» — رواه البخاري.',
    'قال رسول الله ﷺ: «أحَبُّ الأعمالِ إلى اللهِ أدومُها وإنْ قَلَّ» — رواه البخاري.',
    'قال رسول الله ﷺ: «مَن صلَّى البَردَينِ دخلَ الجنَّةَ» (الفجر والعصر) — رواه البخاري.',
    'قال رسول الله ﷺ: «تَبَسُّمُكَ في وجْهِ أخيكَ لكَ صَدَقَةٌ» — رواه الترمذي.',
    'قال رسول الله ﷺ: «مَن يَضمَنْ لي ما بينَ لَحيَيهِ وما بينَ رِجلَيهِ أضمَنْ له الجنَّةَ» — رواه البخاري.',
  ];

  /// 18 heartfelt, comprehensive Duas for the people of Palestine (victory, relief, sustenance, protection).
  static const List<String> palestineDuas = [
    'اللهم انصر إخواننا المستضعفين في فلسطين، واحفظهم بحفظك، وفرّج كربهم، وتقبّل شهداءهم.',
    'اللهم كن لأهلنا في فلسطين عوناً ونصيراً، واشفِ جرحاهم، وآمن روعاتهم، وردّ إليهم أرضهم.',
    'اللهم اربط على قلوب أهل فلسطين، وأنزل عليهم السكينة والثبات، وفرّج عنهم فرجاً عاجلاً غير آجل.',
    'اللهم ارزق أهلنا في فلسطين من واسع فضلك، واكفهم بحلالك، وأطعم جائعهم، وآوِ شريدهم، واكسُ عاريهم.',
    'اللهم احفظ المسجد الأقصى وأهله بحفظك الذي لا يُرام، ورُدّ عنه كيد المعتدين.',
    'اللهم إنا نستودعك أهل فلسطين وأطفالها ونساءها ورجالها، فاحفظهم يا من لا تضيع عنده الودائع.',
    'اللهم اشفِ مرضى وجرحى أهل فلسطين شفاءً لا يغادر سقماً، واجبر كسرهم، وأبدل خوفهم أمناً.',
    'اللهم اكفِ أهلنا في فلسطين ما أهمّهم وما أغمّهم، وانزل عليهم رحمتك ولطفك الخفيّ يا لطيف يا خبير.',
    'اللهم ثبّت أقدام المرابطين في فلسطين، وأنزل عليهم نصرك المبين، واجعل لهم من كل ضيق مخرجاً.',
    'اللهم سخّر لأهل فلسطين جنود السماء والأرض، وهيّئ لهم أسباب الفرج والتمكين والعزّة.',
    'اللهم ارحم شهداء فلسطين وارفع درجاتهم في عليّين، واخلف أهليهم فيهم بخير يا أرحم الراحمين.',
    'اللهم بدّل عسر أهلنا في فلسطين يسراً، وحزنهم فرحاً، وشدّتهم رخاءً وأمناً واستقراراً.',
    'اللهم افتح لأهل فلسطين أبواب رزقك وكفايتك، وبارك في قليلهم، وأغْنهم بفضلك عمّن سواك.',
    'اللهم يا مجيب الدعاء، ارفع البلاء والغلاء والعدوان عن أهل فلسطين، واكتب لهم الفرج القريب.',
    'اللهم احرس أهلنا في غزة وفلسطين بعينك التي لا تنام، واكنفهم بركنك الذي لا يُرام.',
    'اللهم فرّج همّ المهمومين في فلسطين، ونفّس كرب المكروبين، وفكّ أسر المأسورين برحمتك يا قدير.',
    'اللهم أنزل على أهل فلسطين دفئاً وسكينة وطمأنينة، واكفهم شرّ كل ذي شرّ يا قويّ يا عزيز.',
    'اللهم اجعل لأهل فلسطين من بعد الضيق فرجاً، ومن بعد الخوف أمناً، وانصرهم نصراً عزيزاً مؤزّراً.',
  ];

  /// 12 authentic Prophetic Hadiths & virtues on Monday & Thursday fasting.
  static const List<String> mondayThursdayFastingHadiths = [
    'قال ﷺ: «تُعرض الأعمال يوم الإثنين والخميس، فأحبُّ أن يُعرض عملي وأنا صائم» — رواه الترمذي.',
    'قال ﷺ: «تُفتح أبواب الجنة يوم الإثنين ويوم الخميس، فيُغفر لكل عبد لا يشرك بالله شيئاً» — رواه مسلم.',
    'قال ﷺ: «من صام يوماً في سبيل الله باعد الله وجهه عن النار سبعين خريفاً» — متفق عليه.',
    'قال ﷺ: «إن في الجنة باباً يُقال له الريّان، يدخل منه الصائمون يوم القيامة لا يدخل منه أحد غيرهم» — متفق عليه.',
    'سُئل النبي ﷺ عن صوم يوم الإثنين فقال: «ذاك يوم وُلدتُ فيه، ويوم بُعثتُ أو أُنزل عليّ فيه» — رواه مسلم.',
    'قال ﷺ: «الصيام جُنّة وحصن حصين من النار» — رواه أحمد. اغتنم أجر صيام السنة.',
    'قال الله في الحديث القدسي: «كل عمل ابن آدم له إلا الصوم فإنه لي وأنا أجزي به» — متفق عليه.',
    'قال ﷺ: «للصائم فرحتان يفرحهما: إذا أفطر فرح، وإذا لقي ربّه فرح بصومه» — متفق عليه.',
    'قال ﷺ: «الصيام والقرآن يشفعان للعبد يوم القيامة؛ يقول الصيام: أي رب منعته الطعام والشهوات بالنهار فشفّعني فيه» — رواه أحمد.',
    'قال ﷺ: «والذي نفس محمد بيده، لَخلوف فم الصائم أطيب عند الله من ريح المسك» — متفق عليه.',
    'قال ﷺ: «من صام يوماً في سبيل الله جعل الله بينه وبين النار خندقاً كما بين السماء والأرض» — رواه الترمذي.',
    'اغتنم سنة نبيك ﷺ في صيام الإثنين والخميس؛ يومٌ تُرفع فيه الأعمال وتُغفر فيه الذنوب بإذن الله.',
  ];

  /// 10 authentic Prophetic Hadiths & virtues on White Days (13, 14, 15 Hijri) fasting.
  static const List<String> whiteDaysFastingHadiths = [
    'قال أبو هريرة رضي الله عنه: «أوصاني خليلي ﷺ بثلاث: صيام ثلاثة أيام من كل شهر...» — متفق عليه.',
    'قال ﷺ: «صوم ثلاثة أيام من كل شهر صوم الدهر كله» — متفق عليه.',
    'قال ﷺ لأبي ذرّ: «إذا صمتَ من الشهر ثلاثاً فصم ثلاث عشرة وأربع عشرة وخمس عشرة» — رواه الترمذي والنسائي.',
    'عن ابن عباس رضي الله عنهما: «كان رسول الله ﷺ لا يفطر أيام البيض في حضر ولا سفر» — رواه النسائي.',
    'قال ﷺ: «صوم شهر الصبر وثلاثة أيام من كل شهر يُذهبن وحَر الصدر» — رواه أحمد والبزار.',
    'الحسنة بعشر أمثالها؛ فصيام الأيام البيض (١٣، ١٤، ١٥ هجري) يعدل صيام الشهر كاملاً بإذن الله.',
    'قال ﷺ: «من صام يوماً في سبيل الله باعد الله وجهه عن النار سبعين خريفاً» — متفق عليه. لا تفوّت صيام الأيام البيض.',
    'قال ﷺ: «إن في الجنة باباً يُقال له الريّان يدخل منه الصائمون» — متفق عليه. جدّد النية لصيام الأيام البيض.',
    'وصية نبوية عظيمة: صيام ثلاثة أيام من كل شهر هجري كصيام الدهر كله — بادر باغتنام الأيام البيض.',
    'قال ﷺ: «للصائم عند فطره دعوة ما تُرد» — رواه ابن ماجه. استعدّ لصيام الأيام البيض المباركة.',
  ];

  static const int _mondayFastingSlotBaseId = 1970;
  static const int _thursdayFastingSlotBaseId = 1975;
  static const int _fastingWeeksAhead = 4;

  static const int _maxSlotsPerRepeatedAlarm = 6;
  static const List<String> _rotatingAzkar = [
    'سبحان الله وبحمده، سبحان الله العظيم.',
    'لا إله إلا الله وحده لا شريك له، له الملك وله الحمد، وهو على كل شيء قدير.',
    'أستغفر الله العظيم الذي لا إله إلا هو الحي القيوم وأتوب إليه.',
    'اللهم صلِّ وسلِّم على نبينا محمد وعلى آله وصحبه أجمعين.',
    'لا حول ولا قوة إلا بالله العلي العظيم.',
    'سبحان الله، والحمد لله، ولا إله إلا الله، والله أكبر.',
  ];

  /// 18 authentic Prophetic Hadiths on the virtue of reading the Quran,
  /// reward per letter, intercession, and daily constancy (rotated randomly across days).
  static const List<String> dailyQuranVirtueHadiths = [
    'قال ﷺ: «من قرأ حرفاً من كتاب الله فله به حسنة، والحسنة بعشر أمثالها، لا أقول (الم) حرف، ولكن ألف حرف ولام حرف وميم حرف» — رواه الترمذي.',
    'قال ﷺ: «اقرؤوا القرآن فإنه يأتي يوم القيامة شفيعاً لأصحابه» — رواه مسلم.',
    'قال ﷺ: «خيركم من تعلّم القرآن وعلّمه» — رواه البخاري.',
    'قال ﷺ: «الماهر بالقرآن مع السفرة الكرام البررة، والذي يقرأ القرآن ويتتعتع فيه وهو عليه شاق له أجران» — متفق عليه.',
    'قال ﷺ: «يُقال لصاحب القرآن: اقرأ وارتقِ ورتّل كما كنت ترتّل في الدنيا، فإن منزلتك عند آخر آية تقرأها» — رواه أبو داود والترمذي.',
    'قال ﷺ: «أحبُّ الأعمال إلى الله أدومها وإن قلّ» — رواه البخاري. حافظ اليوم على وردك القرآني ولو صفحة واحدة.',
    'قال ﷺ: «إن لله أهلين من الناس: أهل القرآن هم أهل الله وخاصته» — رواه ابن ماجه.',
    'قال ﷺ: «مثل المؤمن الذي يقرأ القرآن كمثل الأترجّة؛ ريحها طيّب وطعمها طيّب» — متفق عليه.',
    'قال ﷺ: «تعاهدوا هذا القرآن، فوالذي نفس محمد بيده لهو أشدّ تفلّتاً من الإبل في عُقُلها» — متفق عليه.',
    'قال ﷺ: «إن الله يرفع بهذا الكتاب أقواماً ويضع به آخرين» — رواه مسلم.',
    'قال ﷺ: «لا حسد إلا في اثنتين: رجل آتاه الله القرآن فهو يقوم به آناء الليل وآناء النهار...» — متفق عليه.',
    'قال ﷺ: «اقرؤوا الزهراوين: البقرة وسورة آل عمران، فإنهما تأتيان يوم القيامة كأنهما غمامتان تحاجّان عن أصحابهما» — رواه مسلم.',
    'قال ﷺ: «من قرأ عشر آيات في ليلة لم يُكتب من الغافلين» — رواه الحاكم.',
    'قال ﷺ: «إن الذي ليس في جوفه شيء من القرآن كالبيت الخرِب» — رواه الترمذي.',
    'قال ﷺ: «ما اجتمع قوم في بيت من بيوت الله يتلون كتاب الله ويتدارسونه بينهم إلا نزلت عليهم السكينة وغشيتهم الرحمة» — رواه مسلم.',
    'قال ﷺ: «الصيام والقرآن يشفعان للعبد يوم القيامة؛ يقول القرآن: منعته النوم بالليل فشفّعني فيه، فيُشفّعان» — رواه أحمد.',
    'صفحة واحدة من المصحف تحوي نحو ٥٠٠ حرف أي أكثر من ٥٠٠٠ حسنة بإذن الله — افتح وردك الآن.',
    'قال ﷺ: «لا تجعلوا بيوتكم مقابر، إن الشيطان ينفر من البيت الذي تُقرأ فيه سورة البقرة» — رواه مسلم.',
  ];
  static const int _dailyQuranSlotBaseId = 1950;
  static const int _dailyQuranDaysAhead = 14;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  AppStrings? _tryStrings() {
    try {
      final ctx = AppConstants.navigatorKey.currentContext;
      if (ctx != null) {
        final fromCtx = AppStrings.maybeOf(ctx);
        if (fromCtx != null) return fromCtx;
      }
    } catch (_) {}
    try {
      return AppStrings.current;
    } catch (_) {
      return null;
    }
  }

  String _tryLocaleCode() {
    try {
      final ctx = AppConstants.navigatorKey.currentContext;
      if (ctx != null) {
        return Localizations.localeOf(ctx).languageCode;
      }
    } catch (_) {}
    return 'ar';
  }

  @override
  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    if (!(Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) return;

    try {
      tz_data.initializeTimeZones();
      final ianaId = await DevicePowerHelper.getDeviceTimeZone();
      tz.Location resolvedLocation;
      if (ianaId != null && ianaId.isNotEmpty) {
        try {
          resolvedLocation = tz.getLocation(ianaId);
        } catch (_) {
          resolvedLocation = _resolveLocationForOffset(DateTime.now().timeZoneOffset);
        }
      } else {
        resolvedLocation = _resolveLocationForOffset(DateTime.now().timeZoneOffset);
      }
      tz.setLocalLocation(resolvedLocation);

      const androidInit = AndroidInitializationSettings('@drawable/ic_stat_zad_almumin');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );

      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse: (response) {
          if (response.actionId == 'stop_adhan' && response.id != null) {
            _plugin.cancel(response.id!);
            NativeAdhanEngine.stopAdhan();
            return;
          }
          _handleNotificationPayload(response.payload);
        },
        onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
      );

      if (Platform.isAndroid) {
        final s = _tryStrings();
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        for (final legacyId in _legacyChannelIds) {
          try {
            await androidImpl?.deleteNotificationChannel(legacyId);
          } catch (_) {}
        }
        await NativeAdhanEngine.ensureAdhanChannel();
        final savedShake = GetItManager.instance.localStorage
                .read<bool>(AppStorageKeys.shakeToSilenceEnabled) ??
            true;
        await NativeAdhanEngine.setShakeToSilenceEnabled(savedShake);
        await androidImpl?.createNotificationChannel(
          AndroidNotificationChannel(
            _hadithChannelId,
            s?.prayerChannelHadithName ?? _hadithChannelName,
            description: s?.prayerChannelHadithDesc ?? _hadithChannelDesc,
            importance: Importance.high,
            sound: const RawResourceAndroidNotificationSound('hadith_alarm'),
            playSound: true,
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.notification,
          ),
        );
        await androidImpl?.createNotificationChannel(
          AndroidNotificationChannel(
            _azkarChannelId,
            s?.diferentAzkar ?? _azkarChannelName,
            description: s?.prayerChannelAzkarDesc ?? _azkarChannelDesc,
            importance: Importance.high,
            sound: const RawResourceAndroidNotificationSound('subhan_allah'),
            playSound: true,
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.notification,
          ),
        );
        await androidImpl?.createNotificationChannel(
          AndroidNotificationChannel(
            _reminderChannelId,
            s?.prayerChannelReminderName ?? _reminderChannelName,
            description: s?.prayerChannelReminderDesc ?? _reminderChannelDesc,
            importance: Importance.high,
            sound: const RawResourceAndroidNotificationSound('notification'),
            playSound: true,
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.notification,
          ),
        );
      }

      _initialized = true;
    } catch (e) {
      PrinterHelper.printError('Notification init failed: $e');
    }
  }

  @override
  Future<NotificationPermissionStatus> checkPermissions() async {
    await init();
    if (kIsWeb || !_initialized) {
      return const NotificationPermissionStatus(
        notificationsGranted: true,
        exactAlarmsGranted: true,
      );
    }

    if (Platform.isAndroid) {
      try {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final notifGranted = await androidImpl?.areNotificationsEnabled() ?? true;
        final exactGranted = await androidImpl?.canScheduleExactNotifications() ?? true;
        return NotificationPermissionStatus(
          notificationsGranted: notifGranted,
          exactAlarmsGranted: exactGranted,
        );
      } catch (e) {
        PrinterHelper.printError('Check notification permissions failed: $e');
      }
    }

    return const NotificationPermissionStatus(
      notificationsGranted: true,
      exactAlarmsGranted: true,
    );
  }

  @override
  Future<NotificationPermissionStatus> requestPermissions() async {
    await init();
    if (kIsWeb || !_initialized) {
      return const NotificationPermissionStatus(
        notificationsGranted: true,
        exactAlarmsGranted: true,
      );
    }

    try {
      if (Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        final current = await checkPermissions();
        if (!current.notificationsGranted) {
          await androidImpl?.requestNotificationsPermission();
        }
        if (!current.exactAlarmsGranted) {
          await androidImpl?.requestExactAlarmsPermission();
        }
        return checkPermissions();
      } else if (Platform.isIOS) {
        final iosImpl = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        final granted = await iosImpl?.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            true;
        return NotificationPermissionStatus(
          notificationsGranted: granted,
          exactAlarmsGranted: true,
        );
      }
    } catch (e) {
      PrinterHelper.printError('Request notification permissions failed: $e');
    }

    return checkPermissions();
  }

  @override
  AdhanVoice getSelectedAdhanVoice() {
    try {
      final raw = GetItManager.instance.localStorage
          .read<String>(AppStorageKeys.selectedAdhanVoice);
      return AdhanVoice.fromStorageKey(raw);
    } catch (_) {
      return AdhanVoice.makkah;
    }
  }

  @override
  Future<void> setSelectedAdhanVoice(AdhanVoice voice) async {
    try {
      await GetItManager.instance.localStorage.write(
        AppStorageKeys.selectedAdhanVoice,
        voice.storageKey,
      );
    } catch (_) {}
  }

  @override
  Future<void> setShakeToSilenceEnabled(bool enabled) async {
    try {
      await GetItManager.instance.localStorage.write(
        AppStorageKeys.shakeToSilenceEnabled,
        enabled,
      );
    } catch (_) {}
    await NativeAdhanEngine.setShakeToSilenceEnabled(enabled);
  }

  @override
  Future<bool> isShakeToSilenceEnabled() async {
    try {
      final stored = GetItManager.instance.localStorage
          .read<bool>(AppStorageKeys.shakeToSilenceEnabled);
      if (stored != null) return stored;
    } catch (_) {}
    return NativeAdhanEngine.isShakeToSilenceEnabled();
  }

  @override
  Future<void> syncAutoMuteForDay(CurrentDayPrayDetailesModel dayModel) async {
    if (!NativeAdhanEngine.isSupported) return;
    final settings = PrayerAutoMuteSettings.readFrom(GetItManager.instance.localStorage);
    final s = _tryStrings();

    final prayerEntries = [
      (PrayTimeType.fajr, s?.fajr ?? 'الفجر', dayModel.fajrTimeModel.time),
      (PrayTimeType.duhr, s?.duhr ?? 'الظهر', dayModel.duhrTimeModel.time),
      (PrayTimeType.asr, s?.asr ?? 'العصر', dayModel.asrTimeModel.time),
      (PrayTimeType.maghrib, s?.maghrib ?? 'المغرب', dayModel.maghripTimeModel.time),
      (PrayTimeType.isha, s?.isha ?? 'العشاء', dayModel.ishaTimeModel.time),
    ];

    final windows = <Map<String, dynamic>>[];
    for (final (type, label, time) in prayerEntries) {
      final win = settings.effectiveWindowFor(type);
      final validTime = !(time.hour == 0 && time.minute == 0);
      windows.add({
        'prayerKey': type.name,
        'prayerLabel': label,
        'adhanHour': time.hour,
        'adhanMinute': time.minute,
        'delayMinutes': win.delayAfterAdhanMinutes,
        'durationMinutes': win.muteDurationMinutes,
        'enabled': settings.enabled && win.enabled && validTime,
      });
    }

    await NativeAdhanEngine.syncAutoMuteSchedule(
      enabled: settings.enabled,
      windowsJson: jsonEncode(windows),
      notifTitlePrefix: s?.prayerAutoMuteNotifTitle ?? 'الهاتف مكتوم وقت الصلاة',
      notifBodyTemplate:
          s?.prayerAutoMuteNotifBody('{time}') ?? 'سيُعاد الصوت تلقائياً الساعة {time}',
      notifUnmuteAction: s?.prayerAutoMuteUnmuteNow ?? 'فك الكتم الآن',
    );
  }

  @override
  Future<void> showTestAdhanNotification() async {
    await init();
    if (!_initialized) return;
    final s = _tryStrings();
    final voice = getSelectedAdhanVoice();
    final voiceTitle = voice.localizedTitle(s);
    final title = s?.prayerTestAdhanTitle(voiceTitle) ?? 'تجربة الأذان • ${voice.titleAr}';
    final body = s?.prayerTestAdhanBody ?? 'الإشعارات وصوت الأذان يعملان بنجاح على جهازك';
    final stopLabel = s?.prayerStopAdhanAction ?? 'إيقاف الأذان';

    if (NativeAdhanEngine.isSupported) {
      final played = await NativeAdhanEngine.playAdhanNow(
        id: 9999,
        title: title,
        body: body,
        rawName: voice.rawName,
        stopLabel: stopLabel,
      );
      if (played) return;
    }

    await _plugin.show(
      9999,
      title,
      body,
      _adhanNotificationDetails(
        body: body,
        voice: voice,
      ),
    );
  }

  @override
  Future<void> scheduleTestAdhanInSeconds(int seconds) async {
    await init();
    if (!_initialized) return;
    final s = _tryStrings();
    final voice = getSelectedAdhanVoice();
    final voiceTitle = voice.localizedTitle(s);
    final title =
        s?.prayerScheduledTestAdhanTitle(voiceTitle) ?? 'اختبار الأذان المجدول • ${voice.titleAr}';
    final body =
        s?.prayerScheduledTestAdhanBody ?? 'نجحت جدولة الأذان في الخلفية بدقة على جهازك';
    final stopLabel = s?.prayerStopAdhanAction ?? 'إيقاف الأذان';

    if (NativeAdhanEngine.isSupported) {
      await _plugin.cancel(9998);
      final scheduledNative = await NativeAdhanEngine.scheduleTestAdhan(
        id: 9998,
        delaySeconds: seconds,
        title: title,
        body: body,
        rawName: voice.rawName,
        stopLabel: stopLabel,
      );
      if (scheduledNative) return;
    }

    final scheduleMode = await _preferredScheduleMode(forAdhan: true);
    final when = tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds));
    await _plugin.zonedSchedule(
      9998,
      title,
      body,
      when,
      _adhanNotificationDetails(
        body: body,
        voice: voice,
      ),
      androidScheduleMode: scheduleMode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  @override
  Future<void> cancelAlarm(AlarmType alarmType) async {
    await init();
    if (!_initialized) return;
    try {
      final id = _notificationId(alarmType);
      await _plugin.cancel(id);
      if (_isAdhanType(alarmType)) {
        await NativeAdhanEngine.cancelAdhan(id);
      } else {
        await NativeAdhanEngine.cancelReminder(id);
      }
      if (alarmType == AlarmType.whiteDaysFasting) {
        for (int i = 0; i < 3; i++) {
          await _plugin.cancel(1900 + i);
          await NativeAdhanEngine.cancelReminder(1900 + i);
        }
      }
      if (alarmType == AlarmType.quranPageEveryDay) {
        for (int i = 0; i < _dailyQuranDaysAhead; i++) {
          await _plugin.cancel(_dailyQuranSlotBaseId + i);
          await NativeAdhanEngine.cancelReminder(_dailyQuranSlotBaseId + i);
        }
      }
      if (alarmType == AlarmType.mondayFasting) {
        for (int i = 0; i < _fastingWeeksAhead; i++) {
          await _plugin.cancel(_mondayFastingSlotBaseId + i);
          await NativeAdhanEngine.cancelReminder(_mondayFastingSlotBaseId + i);
        }
      }
      if (alarmType == AlarmType.thursdayFasting) {
        for (int i = 0; i < _fastingWeeksAhead; i++) {
          await _plugin.cancel(_thursdayFastingSlotBaseId + i);
          await NativeAdhanEngine.cancelReminder(_thursdayFastingSlotBaseId + i);
        }
      }
      for (int slot = 0; slot < _maxSlotsPerRepeatedAlarm; slot++) {
        await _plugin.cancel(_repeatedSlotId(alarmType, slot));
        await NativeAdhanEngine.cancelReminder(_repeatedSlotId(alarmType, slot));
      }
    } catch (e) {
      PrinterHelper.printError('Cancel alarm failed: $e');
    }
  }

  @override
  Future<void> syncAlarm(AlarmModel alarmModel) async {
    await init();
    if (!_initialized) return;

    final id = _notificationId(alarmModel.alarmType);
    if (!alarmModel.isActive) {
      await cancelAlarm(alarmModel.alarmType);
      return;
    }

    final scheduleMode = await _preferredScheduleMode();

    try {
      if (alarmModel is PeriodicAlarmModel) {
        if (_isAdhanType(alarmModel.alarmType) &&
            alarmModel.time.hour == 0 &&
            alarmModel.time.minute == 0) {
          return;
        }
        await _schedulePeriodicAlarm(id, alarmModel, scheduleMode);
      } else if (alarmModel is RepeatedAlarmModel) {
        await _scheduleRepeatedAlarm(id, alarmModel, scheduleMode);
      }
    } catch (e) {
      PrinterHelper.printError('Schedule alarm failed (${alarmModel.alarmType}): $e');
    }
  }

  @override
  Future<void> scheduleDailyPrayerAlarms(
    CurrentDayPrayDetailesModel dayModel, {
    Map<AlarmType, bool>? enabledMap,
  }) async {
    await init();
    if (!_initialized) return;

    final scheduleMode = await _preferredScheduleMode(forAdhan: true);

    final prayers = [
      (
        AlarmType.fajrAdhan,
        _defaultTitleFor(AlarmType.fajrAdhan),
        _defaultBodyFor(AlarmType.fajrAdhan),
        dayModel.fajrTimeModel.time,
      ),
      (
        AlarmType.duhrAdhan,
        _defaultTitleFor(AlarmType.duhrAdhan),
        _defaultBodyFor(AlarmType.duhrAdhan),
        dayModel.duhrTimeModel.time,
      ),
      (
        AlarmType.asrAdhan,
        _defaultTitleFor(AlarmType.asrAdhan),
        _defaultBodyFor(AlarmType.asrAdhan),
        dayModel.asrTimeModel.time,
      ),
      (
        AlarmType.maghribAdhan,
        _defaultTitleFor(AlarmType.maghribAdhan),
        _defaultBodyFor(AlarmType.maghribAdhan),
        dayModel.maghripTimeModel.time,
      ),
      (
        AlarmType.ishaAdhan,
        _defaultTitleFor(AlarmType.ishaAdhan),
        _defaultBodyFor(AlarmType.ishaAdhan),
        dayModel.ishaTimeModel.time,
      ),
    ];

    final activeVoice = getSelectedAdhanVoice();
    final stopLabel = _tryStrings()?.prayerStopAdhanAction ?? 'إيقاف الأذان';

    for (final (type, title, body, time) in prayers) {
      final isEnabled = enabledMap?[type] ?? true;
      final id = _notificationId(type);
      if (!isEnabled) {
        await _plugin.cancel(id);
        await NativeAdhanEngine.cancelAdhan(id);
        continue;
      }
      if (time.hour == 0 && time.minute == 0) continue;

      if (NativeAdhanEngine.isSupported) {
        // Always clear any legacy plugin-scheduled Adhan so there is zero double audio.
        await _plugin.cancel(id);
        final scheduledNative = await NativeAdhanEngine.scheduleDailyAdhan(
          id: id,
          hour: time.hour,
          minute: time.minute,
          title: title,
          body: body,
          rawName: activeVoice.rawName,
          stopLabel: stopLabel,
          prayerKey: type.name,
        );
        if (scheduledNative) continue;
      }

      final scheduled = _nextInstanceOfTime(time.hour, time.minute);
      try {
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          scheduled,
          _adhanNotificationDetails(body: body),
          androidScheduleMode: scheduleMode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
          payload: 'open_pray_times',
        );
      } catch (e) {
        PrinterHelper.printError('Prayer alarm schedule error ($type): $e');
      }
    }

    // Automatically sync Morning Azkar with Fajr Adhan and Evening Azkar with Asr Adhan
    final reminderMode = await _preferredScheduleMode(forAdhan: false);
    final autoAzkar = [
      (AlarmType.morningAzkar, dayModel.fajrTimeModel.time),
      (AlarmType.eveningAzkar, dayModel.asrTimeModel.time),
    ];
    for (final (azkarType, prayTime) in autoAzkar) {
      final isEnabled = enabledMap?[azkarType] ?? true;
      final id = _notificationId(azkarType);
      if (!isEnabled) {
        await _plugin.cancel(id);
        await NativeAdhanEngine.cancelReminder(id);
        continue;
      }
      if (prayTime.hour == 0 && prayTime.minute == 0) continue;

      final scheduled = _nextInstanceOfTime(prayTime.hour, prayTime.minute);
      final title = _defaultTitleFor(azkarType);
      final body = _defaultBodyFor(azkarType);
      try {
        await _scheduleSmartReminder(
          id: id,
          scheduled: scheduled,
          repeatMode: 'daily',
          hour: prayTime.hour,
          minute: prayTime.minute,
          channelId: _azkarChannelId,
          title: title,
          body: body,
          details: _azkarNotificationDetails(body),
          scheduleMode: reminderMode,
          payload: _payloadFor(azkarType),
          matchComponents: DateTimeComponents.time,
        );
      } catch (e) {
        PrinterHelper.printError('Auto azkar schedule error ($azkarType): $e');
      }
    }

    // Keep native Prayer Auto-Mute windows synced with today's prayer schedule
    await syncAutoMuteForDay(dayModel);
  }

  /// Routes scheduled reminder notifications through [NativeAdhanEngine] on
  /// Android so Shake-to-Silence works instantaneously even when the app is
  /// closed, while falling back to `flutter_local_notifications` on iOS.
  Future<void> _scheduleSmartReminder({
    required int id,
    required tz.TZDateTime scheduled,
    required String repeatMode,
    required int hour,
    required int minute,
    int weekday = 0,
    required String channelId,
    required String title,
    required String body,
    required NotificationDetails details,
    required AndroidScheduleMode scheduleMode,
    required String payload,
    DateTimeComponents? matchComponents,
  }) async {
    if (NativeAdhanEngine.isSupported) {
      await _plugin.cancel(id);
      final ok = await NativeAdhanEngine.scheduleReminder(
        id: id,
        triggerAtMillis: scheduled.millisecondsSinceEpoch,
        repeatMode: repeatMode,
        hour: hour,
        minute: minute,
        weekday: weekday,
        channelId: channelId,
        title: title,
        body: body,
        payload: payload,
      );
      if (ok) return;
    }

    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      details,
      androidScheduleMode: scheduleMode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: matchComponents,
      payload: payload,
    );
  }

  Future<AndroidScheduleMode> _preferredScheduleMode({bool forAdhan = false}) async {
    if (!Platform.isAndroid) return AndroidScheduleMode.exactAllowWhileIdle;
    final status = await checkPermissions();
    if (!status.exactAlarmsGranted) {
      return AndroidScheduleMode.inexactAllowWhileIdle;
    }
    return forAdhan
        ? AndroidScheduleMode.alarmClock
        : AndroidScheduleMode.exactAllowWhileIdle;
  }

  Future<void> _schedulePeriodicAlarm(
    int id,
    PeriodicAlarmModel model,
    AndroidScheduleMode scheduleMode,
  ) async {
    final isAdhan = _isAdhanType(model.alarmType);
    final title = _defaultTitleFor(model.alarmType, fallback: model.title);
    final body = _defaultBodyFor(model.alarmType);

    if (isAdhan && NativeAdhanEngine.isSupported) {
      await _plugin.cancel(id);
      final activeVoice = getSelectedAdhanVoice();
      final stopLabel = _tryStrings()?.prayerStopAdhanAction ?? 'إيقاف الأذان';
      final scheduledNative = await NativeAdhanEngine.scheduleDailyAdhan(
        id: id,
        hour: model.time.hour,
        minute: model.time.minute,
        title: title,
        body: body,
        rawName: activeVoice.rawName,
        stopLabel: stopLabel,
        prayerKey: model.alarmType.name,
      );
      if (scheduledNative) return;
    }

    final details = isAdhan
        ? _adhanNotificationDetails(body: body)
        : _reminderNotificationDetails(body: body);

    if (model.alarmType == AlarmType.whiteDaysFasting) {
      await _scheduleWhiteDaysReminders(model, scheduleMode);
      return;
    }
    if (model.alarmType == AlarmType.quranPageEveryDay) {
      await _scheduleDailyQuranReminders(model, scheduleMode);
      return;
    }
    if (model.alarmType == AlarmType.mondayFasting ||
        model.alarmType == AlarmType.thursdayFasting) {
      await _scheduleWeeklyFastingReminders(model, scheduleMode);
      return;
    }

    final weekday = _weekdayForAlarm(model.alarmType);
    final scheduled = weekday != null
        ? _nextInstanceOfWeekdayTime(weekday, model.time.hour, model.time.minute)
        : _nextInstanceOfTime(model.time.hour, model.time.minute);

    await _scheduleSmartReminder(
      id: id,
      scheduled: scheduled,
      repeatMode: weekday != null ? 'weekly' : 'daily',
      hour: model.time.hour,
      minute: model.time.minute,
      weekday: weekday ?? 0,
      channelId: _reminderChannelId,
      title: title,
      body: body,
      details: details,
      scheduleMode: scheduleMode,
      payload: _payloadFor(model.alarmType),
      matchComponents: weekday != null
          ? DateTimeComponents.dayOfWeekAndTime
          : DateTimeComponents.time,
    );
  }

  Future<void> _scheduleWhiteDaysReminders(
    PeriodicAlarmModel model,
    AndroidScheduleMode scheduleMode,
  ) async {
    for (int i = 0; i < 3; i++) {
      await _plugin.cancel(1900 + i);
      await NativeAdhanEngine.cancelReminder(1900 + i);
    }
    final upcoming = HijriCalendarService.upcomingWhiteDaysReminders(
      DateTime.now(),
      hour: model.time.hour,
      minute: model.time.minute,
      count: 3,
    );
    final s = _tryStrings();
    final localeCode = _tryLocaleCode();
    final whitePool = List<String>.from(whiteDaysFastingHadiths)..shuffle(Random());
    for (int i = 0; i < upcoming.length; i++) {
      final item = upcoming[i];
      final tzTime = tz.TZDateTime.from(item.fireAt, tz.local);
      final dayLabel =
          '${item.fastingHijriDay.day.localizedNumber(localeCode)} ${item.fastingHijriDay.monthName(localeCode: localeCode, strings: s)}';
      final virtue = whitePool[i % whitePool.length];
      final body = s?.prayerWhiteDaysTomorrowPrefix(dayLabel, virtue) ??
          'غداً ($dayLabel) من الأيام البيض • $virtue';
      await _scheduleSmartReminder(
        id: 1900 + i,
        scheduled: tzTime,
        repeatMode: 'once',
        hour: model.time.hour,
        minute: model.time.minute,
        channelId: _reminderChannelId,
        title: _defaultTitleFor(AlarmType.whiteDaysFasting),
        body: body,
        details: _reminderNotificationDetails(body: body),
        scheduleMode: scheduleMode,
        payload: 'open_hijri_calendar',
      );
    }
  }

  /// Schedules 4 upcoming Monday or Thursday fasting reminders (evening before or
  /// configured time), each with a freshly shuffled authentic fasting Hadith.
  Future<void> _scheduleWeeklyFastingReminders(
    PeriodicAlarmModel model,
    AndroidScheduleMode scheduleMode,
  ) async {
    final isMonday = model.alarmType == AlarmType.mondayFasting;
    final baseId = isMonday ? _mondayFastingSlotBaseId : _thursdayFastingSlotBaseId;
    final weekday = isMonday ? DateTime.sunday : DateTime.wednesday;
    await _plugin.cancel(_notificationId(model.alarmType));
    await NativeAdhanEngine.cancelReminder(_notificationId(model.alarmType));
    for (int i = 0; i < _fastingWeeksAhead; i++) {
      await _plugin.cancel(baseId + i);
      await NativeAdhanEngine.cancelReminder(baseId + i);
    }

    final pool = List<String>.from(mondayThursdayFastingHadiths)..shuffle(Random());
    final firstFire = _nextInstanceOfWeekdayTime(weekday, model.time.hour, model.time.minute);
    final title = _defaultTitleFor(model.alarmType);

    for (int w = 0; w < _fastingWeeksAhead; w++) {
      final fireAt = firstFire.add(Duration(days: w * 7));
      final body = pool[w % pool.length];
      await _scheduleSmartReminder(
        id: baseId + w,
        scheduled: fireAt,
        repeatMode: 'once',
        hour: model.time.hour,
        minute: model.time.minute,
        channelId: _reminderChannelId,
        title: title,
        body: body,
        details: _reminderNotificationDetails(body: body),
        scheduleMode: scheduleMode,
        payload: 'open_home',
      );
    }
  }

  /// Schedules 14 upcoming daily Quran-wird notifications, each with a freshly
  /// shuffled authentic Hadith on the virtues and rewards of reading the Quran.
  Future<void> _scheduleDailyQuranReminders(
    PeriodicAlarmModel model,
    AndroidScheduleMode scheduleMode,
  ) async {
    await _plugin.cancel(_notificationId(AlarmType.quranPageEveryDay));
    await NativeAdhanEngine.cancelReminder(_notificationId(AlarmType.quranPageEveryDay));
    for (int i = 0; i < _dailyQuranDaysAhead; i++) {
      await _plugin.cancel(_dailyQuranSlotBaseId + i);
      await NativeAdhanEngine.cancelReminder(_dailyQuranSlotBaseId + i);
    }

    final pool = List<String>.from(dailyQuranVirtueHadiths)..shuffle(Random());
    final firstFire = _nextInstanceOfTime(model.time.hour, model.time.minute);

    final title = _defaultTitleFor(AlarmType.quranPageEveryDay);
    for (int dayOffset = 0; dayOffset < _dailyQuranDaysAhead; dayOffset++) {
      final fireAt = firstFire.add(Duration(days: dayOffset));
      final body = pool[dayOffset % pool.length];
      await _scheduleSmartReminder(
        id: _dailyQuranSlotBaseId + dayOffset,
        scheduled: fireAt,
        repeatMode: 'once',
        hour: model.time.hour,
        minute: model.time.minute,
        channelId: _reminderChannelId,
        title: title,
        body: body,
        details: _reminderNotificationDetails(body: body),
        scheduleMode: scheduleMode,
        payload: 'open_quran',
      );
    }
  }

  Future<void> _scheduleRepeatedAlarm(
    int id,
    RepeatedAlarmModel model,
    AndroidScheduleMode scheduleMode,
  ) async {
    // Clear legacy single periodic notification + previous slots first
    await _plugin.cancel(id);
    await NativeAdhanEngine.cancelReminder(id);
    for (int slot = 0; slot < _maxSlotsPerRepeatedAlarm; slot++) {
      await _plugin.cancel(_repeatedSlotId(model.alarmType, slot));
      await NativeAdhanEngine.cancelReminder(_repeatedSlotId(model.alarmType, slot));
    }

    if (model.repeatAlarmType == RepeatAlarmType.none) return;

    final slots = _harmoniousDaytimeSlots(model.alarmType, model.repeatAlarmType);
    final rng = Random();

    for (int i = 0; i < slots.length; i++) {
      final (hour, minute) = slots[i];
      final slotId = _repeatedSlotId(model.alarmType, i);
      final scheduled = _nextInstanceOfTime(hour, minute);

      final String title;
      final String body;
      final String channelId;
      final NotificationDetails details;
      final String payload;

      switch (model.alarmType) {
        case AlarmType.hadith:
          title = _defaultTitleFor(AlarmType.hadith);
          body = _authenticHadiths[(rng.nextInt(_authenticHadiths.length) + i) % _authenticHadiths.length];
          channelId = _hadithChannelId;
          details = _hadithNotificationDetails(body);
          payload = 'open_hadith';
          break;
        case AlarmType.diferentAzkar:
          title = _defaultTitleFor(AlarmType.diferentAzkar);
          body = _rotatingAzkar[(rng.nextInt(_rotatingAzkar.length) + i) % _rotatingAzkar.length];
          channelId = _azkarChannelId;
          details = _azkarNotificationDetails(body);
          payload = 'open_azkar';
          break;
        case AlarmType.duaPhalastine:
          title = _defaultTitleFor(AlarmType.duaPhalastine);
          body = palestineDuas[(rng.nextInt(palestineDuas.length) + i) % palestineDuas.length];
          channelId = _reminderChannelId;
          details = _reminderNotificationDetails(body: body);
          payload = 'open_home';
          break;
        default:
          title = _defaultTitleFor(model.alarmType, fallback: model.title);
          body = _defaultBodyFor(model.alarmType);
          channelId = _reminderChannelId;
          details = _reminderNotificationDetails(body: body);
          payload = 'open_home';
          break;
      }

      await _scheduleSmartReminder(
        id: slotId,
        scheduled: scheduled,
        repeatMode: 'daily',
        hour: hour,
        minute: minute,
        channelId: channelId,
        title: title,
        body: body,
        details: details,
        scheduleMode: scheduleMode,
        payload: payload,
        matchComponents: DateTimeComponents.time,
      );
    }
  }

  /// Harmonious staggered daytime times (never firing overnight and never
  /// colliding between Hadith, Azkar, and Dua).
  List<(int, int)> _harmoniousDaytimeSlots(
    AlarmType type,
    RepeatAlarmType frequency,
  ) {
    switch (type) {
      case AlarmType.hadith:
        switch (frequency) {
          case RepeatAlarmType.high:
            return const [(9, 30), (13, 30), (17, 15), (21, 0)];
          case RepeatAlarmType.medium:
            return const [(10, 0), (16, 30), (21, 0)];
          case RepeatAlarmType.low:
            return const [(10, 0), (20, 30)];
          case RepeatAlarmType.rare:
            return const [(11, 0)];
          case RepeatAlarmType.none:
            return const [];
        }
      case AlarmType.diferentAzkar:
        switch (frequency) {
          case RepeatAlarmType.high:
            return const [(8, 15), (11, 30), (14, 45), (18, 30), (21, 45)];
          case RepeatAlarmType.medium:
            return const [(8, 30), (14, 30), (21, 15)];
          case RepeatAlarmType.low:
            return const [(9, 0), (20, 0)];
          case RepeatAlarmType.rare:
            return const [(14, 30)];
          case RepeatAlarmType.none:
            return const [];
        }
      case AlarmType.duaPhalastine:
        switch (frequency) {
          case RepeatAlarmType.high:
            return const [(10, 30), (16, 0), (22, 0)];
          case RepeatAlarmType.medium:
            return const [(16, 0), (22, 0)];
          case RepeatAlarmType.low:
            return const [(16, 0)];
          case RepeatAlarmType.rare:
            return const [(21, 30)];
          case RepeatAlarmType.none:
            return const [];
        }
      default:
        return const [(12, 0)];
    }
  }

  int _repeatedSlotId(AlarmType type, int slot) => 2000 + (type.index * 20) + slot;

  void _handleNotificationPayload(String? payload) {
    switch (payload) {
      case 'open_hadith':
      case 'open_home':
        NavigatorHelper.pushReplacementNamed(AppRoutes.home);
        break;
      case 'open_azkar':
        NavigatorHelper.pushReplacementNamed(AppRoutes.allAzkars);
        break;
      case 'open_quran':
        NavigatorHelper.pushReplacementNamed(AppRoutes.quran);
        break;
      case 'open_pray_times':
        NavigatorHelper.pushReplacementNamed(AppRoutes.prayTimes);
        break;
      default:
        break;
    }
  }

  NotificationDetails _adhanNotificationDetails({String? body, AdhanVoice? voice}) {
    final s = _tryStrings();
    final activeVoice = voice ?? getSelectedAdhanVoice();
    final voiceTitle = activeVoice.localizedTitle(s);
    return NotificationDetails(
      android: AndroidNotificationDetails(
        activeVoice.channelId,
        s?.prayerChannelAdhanName(voiceTitle) ?? 'الأذان • ${activeVoice.titleAr}',
        channelDescription: s?.prayerChannelAdhanDesc ?? _adhanChannelDesc,
        importance: Importance.max,
        priority: Priority.max,
        sound: RawResourceAndroidNotificationSound(activeVoice.rawName),
        playSound: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        fullScreenIntent: true,
        autoCancel: true,
        styleInformation: body != null ? BigTextStyleInformation(body) : null,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            'stop_adhan',
            s?.prayerStopAdhanAction ?? 'إيقاف الأذان',
            cancelNotification: true,
            showsUserInterface: false,
          ),
        ],
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: '${activeVoice.rawName}.caf',
      ),
    );
  }

  NotificationDetails _hadithNotificationDetails(String body) {
    final s = _tryStrings();
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _hadithChannelId,
        s?.prayerChannelHadithName ?? _hadithChannelName,
        channelDescription: s?.prayerChannelHadithDesc ?? _hadithChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        sound: const RawResourceAndroidNotificationSound('hadith_alarm'),
        playSound: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'hadith_alarm.caf',
      ),
    );
  }

  NotificationDetails _azkarNotificationDetails(String body) {
    final s = _tryStrings();
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _azkarChannelId,
        s?.diferentAzkar ?? _azkarChannelName,
        channelDescription: s?.prayerChannelAzkarDesc ?? _azkarChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        sound: const RawResourceAndroidNotificationSound('subhan_allah'),
        playSound: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation(body),
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'subhan_allah.caf',
      ),
    );
  }

  NotificationDetails _reminderNotificationDetails({String? body}) {
    final s = _tryStrings();
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _reminderChannelId,
        s?.prayerChannelReminderName ?? _reminderChannelName,
        channelDescription: s?.prayerChannelReminderDesc ?? _reminderChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        sound: const RawResourceAndroidNotificationSound('notification'),
        playSound: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
        visibility: NotificationVisibility.public,
        styleInformation: body != null ? BigTextStyleInformation(body) : null,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'notification.caf',
      ),
    );
  }

  int _notificationId(AlarmType type) => 1000 + type.index;

  bool _isAdhanType(AlarmType type) =>
      type == AlarmType.fajrAdhan ||
      type == AlarmType.duhrAdhan ||
      type == AlarmType.asrAdhan ||
      type == AlarmType.maghribAdhan ||
      type == AlarmType.ishaAdhan;

  int? _weekdayForAlarm(AlarmType type) {
    switch (type) {
      case AlarmType.quranKahfSure:
        return DateTime.friday;
      case AlarmType.mondayFasting:
        return DateTime.monday;
      case AlarmType.thursdayFasting:
        return DateTime.thursday;
      default:
        return null;
    }
  }

  String _defaultTitleFor(AlarmType type, {String fallback = ''}) {
    final s = _tryStrings();
    switch (type) {
      case AlarmType.fajrAdhan:
        return s?.prayerAdhanFajrTitle ?? 'أذان الفجر';
      case AlarmType.duhrAdhan:
        return s?.prayerAdhanDhuhrTitle ?? 'أذان الظهر';
      case AlarmType.asrAdhan:
        return s?.prayerAdhanAsrTitle ?? 'أذان العصر';
      case AlarmType.maghribAdhan:
        return s?.prayerAdhanMaghribTitle ?? 'أذان المغرب';
      case AlarmType.ishaAdhan:
        return s?.prayerAdhanIshaTitle ?? 'أذان العشاء';
      case AlarmType.morningAzkar:
        return s?.morningZikr ?? 'أذكار الصباح';
      case AlarmType.eveningAzkar:
        return s?.eveningZikr ?? 'أذكار المساء';
      case AlarmType.diferentAzkar:
        return s?.diferentAzkar ?? 'أذكار متنوعة';
      case AlarmType.quranPageEveryDay:
        return s?.prayerDailyQuranWirdTitle ?? 'الورد القرآني اليومي';
      case AlarmType.quranKahfSure:
        return s?.prayerKahfFridayTitle ?? 'سورة الكهف • يوم الجمعة';
      case AlarmType.mondayFasting:
        return s?.prayerMondayFastingReminderTitle ?? 'تذكير صيام يوم الإثنين';
      case AlarmType.thursdayFasting:
        return s?.prayerThursdayFastingReminderTitle ?? 'تذكير صيام يوم الخميس';
      case AlarmType.whiteDaysFasting:
        return s?.prayerWhiteDaysReminderTitle ?? 'تذكير صيام الأيام البيض';
      case AlarmType.hadith:
        return s?.provetMuhammedHadith ?? 'حديث الرسول ﷺ';
      case AlarmType.duaPhalastine:
        return s?.duaForPhalastinePeople ?? 'الدعاء لأهل فلسطين';
    }
  }

  String _defaultBodyFor(AlarmType type) {
    switch (type) {
      case AlarmType.fajrAdhan:
        return 'حيّ على الصلاة، حيّ على الفلاح • حان الآن موعد صلاة الفجر';
      case AlarmType.duhrAdhan:
        return 'حيّ على الصلاة، حيّ على الفلاح • حان الآن موعد صلاة الظهر';
      case AlarmType.asrAdhan:
        return 'حيّ على الصلاة، حيّ على الفلاح • حان الآن موعد صلاة العصر';
      case AlarmType.maghribAdhan:
        return 'حيّ على الصلاة، حيّ على الفلاح • حان الآن موعد صلاة المغرب';
      case AlarmType.ishaAdhan:
        return 'حيّ على الصلاة، حيّ على الفلاح • حان الآن موعد صلاة العشاء';
      case AlarmType.morningAzkar:
        return 'أصبحنا وأصبح الملك لله • حان وقت قراءة أذكار الصباح لتحصين يومك.';
      case AlarmType.eveningAzkar:
        return 'أمسينا وأمسى الملك لله • حان وقت قراءة أذكار المساء.';
      case AlarmType.diferentAzkar:
        return 'سبحان الله وبحمده، سبحان الله العظيم.';
      case AlarmType.quranPageEveryDay:
        return dailyQuranVirtueHadiths[Random().nextInt(dailyQuranVirtueHadiths.length)];
      case AlarmType.quranKahfSure:
        return 'نور ما بين الجمعتين • لا تنسَ قراءة سورة الكهف يوم الجمعة.';
      case AlarmType.mondayFasting:
        return mondayThursdayFastingHadiths[Random().nextInt(mondayThursdayFastingHadiths.length)];
      case AlarmType.thursdayFasting:
        return mondayThursdayFastingHadiths[Random().nextInt(mondayThursdayFastingHadiths.length)];
      case AlarmType.whiteDaysFasting:
        return whiteDaysFastingHadiths[Random().nextInt(whiteDaysFastingHadiths.length)];
      case AlarmType.hadith:
        return _authenticHadiths.first;
      case AlarmType.duaPhalastine:
        return palestineDuas[Random().nextInt(palestineDuas.length)];
    }
  }

  String _payloadFor(AlarmType type) {
    switch (type) {
      case AlarmType.fajrAdhan:
      case AlarmType.duhrAdhan:
      case AlarmType.asrAdhan:
      case AlarmType.maghribAdhan:
      case AlarmType.ishaAdhan:
        return 'open_pray_times';
      case AlarmType.morningAzkar:
      case AlarmType.eveningAzkar:
      case AlarmType.diferentAzkar:
        return 'open_azkar';
      case AlarmType.quranPageEveryDay:
      case AlarmType.quranKahfSure:
        return 'open_quran';
      case AlarmType.hadith:
        return 'open_hadith';
      case AlarmType.whiteDaysFasting:
        return 'open_hijri_calendar';
      default:
        return 'open_home';
    }
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.TZDateTime _nextInstanceOfWeekdayTime(int weekday, int hour, int minute) {
    var scheduled = _nextInstanceOfTime(hour, minute);
    while (scheduled.weekday != weekday) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  tz.Location _resolveLocationForOffset(Duration offset) {
    final offsetMs = offset.inMilliseconds;
    // Try matching a real tz database location with identical current offset first
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.currentTimeZone.offset == offsetMs) {
        return location;
      }
    }
    final hours = offset.inHours;
    final sign = hours >= 0 ? '-' : '+';
    final etcName = 'Etc/GMT$sign${hours.abs()}';
    try {
      return tz.getLocation(etcName);
    } catch (_) {
      return tz.UTC;
    }
  }
}
