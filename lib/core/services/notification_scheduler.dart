import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../features/alarm/data/models/alarm_model.dart';
import '../../features/pray_times/data/models/current_day_pray_detailes_model.dart';
import '../helpers/printer_helper.dart';
import '../utils/enums/enums.dart';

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
}

class LocalNotificationScheduler implements INotificationScheduler {
  static const String _adhanChannelId = 'zad_almumin_adhan_v3';
  static const String _adhanChannelName = 'تنبيهات الأذان';
  static const String _adhanChannelDesc = 'إشعارات مواقيت الصلاة بصوت أذان المدينة المنورة';
  static const String _reminderChannelId = 'zad_almumin_reminders_v3';
  static const String _reminderChannelName = 'أذكار وتنبيهات زاد المؤمن';
  static const String _reminderChannelDesc = 'تنبيهات الأذكار والورد اليومي وسورة الكهف والصيام';
  static const List<String> _legacyChannelIds = [
    'zad_almumin_adhan_channel',
    'zad_almumin_adhan_v2',
    'zad_almumin_reminders_v2',
  ];

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  @override
  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    if (!(Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) return;

    try {
      tz_data.initializeTimeZones();
      final offset = DateTime.now().timeZoneOffset;
      tz.setLocalLocation(_resolveLocationForOffset(offset));

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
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
          }
        },
        onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
      );

      if (Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        for (final legacyId in _legacyChannelIds) {
          try {
            await androidImpl?.deleteNotificationChannel(legacyId);
          } catch (_) {}
        }
        await androidImpl?.createNotificationChannel(
          const AndroidNotificationChannel(
            _adhanChannelId,
            _adhanChannelName,
            description: _adhanChannelDesc,
            importance: Importance.max,
            sound: RawResourceAndroidNotificationSound('adhan_madina'),
            playSound: true,
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.alarm,
          ),
        );
        await androidImpl?.createNotificationChannel(
          const AndroidNotificationChannel(
            _reminderChannelId,
            _reminderChannelName,
            description: _reminderChannelDesc,
            importance: Importance.high,
            sound: RawResourceAndroidNotificationSound('notification'),
            playSound: true,
            enableVibration: true,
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
  Future<void> showTestAdhanNotification() async {
    await init();
    if (!_initialized) return;
    await _plugin.show(
      9999,
      'زاد المؤمن • تجربة الأذان',
      'الإشعارات وصوت الأذان يعملان بنجاح على جهازك',
      _adhanNotificationDetails(),
    );
  }

  @override
  Future<void> scheduleTestAdhanInSeconds(int seconds) async {
    await init();
    if (!_initialized) return;
    final scheduleMode = await _preferredScheduleMode(forAdhan: true);
    final when = tz.TZDateTime.now(tz.local).add(Duration(seconds: seconds));
    await _plugin.zonedSchedule(
      9998,
      'زاد المؤمن • اختبار الأذان المجدول',
      'نجحت جدولة الأذان في الخلفية بدقة على جهازك',
      when,
      _adhanNotificationDetails(),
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
      await _plugin.cancel(_notificationId(alarmType));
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
      await _plugin.cancel(id);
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
      (AlarmType.fajrAdhan, 'حان الآن موعد أذان الفجر', dayModel.fajrTimeModel.time),
      (AlarmType.duhrAdhan, 'حان الآن موعد أذان الظهر', dayModel.duhrTimeModel.time),
      (AlarmType.asrAdhan, 'حان الآن موعد أذان العصر', dayModel.asrTimeModel.time),
      (AlarmType.maghribAdhan, 'حان الآن موعد أذان المغرب', dayModel.maghripTimeModel.time),
      (AlarmType.ishaAdhan, 'حان الآن موعد أذان العشاء', dayModel.ishaTimeModel.time),
    ];

    for (final (type, title, time) in prayers) {
      final isEnabled = enabledMap?[type] ?? true;
      final id = _notificationId(type);
      if (!isEnabled) {
        await _plugin.cancel(id);
        continue;
      }
      if (time.hour == 0 && time.minute == 0) continue;

      final scheduled = _nextInstanceOfTime(time.hour, time.minute);
      try {
        await _plugin.zonedSchedule(
          id,
          'زاد المؤمن',
          title,
          scheduled,
          _adhanNotificationDetails(),
          androidScheduleMode: scheduleMode,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (e) {
        PrinterHelper.printError('Prayer alarm schedule error ($type): $e');
      }
    }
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
    final details = isAdhan ? _adhanNotificationDetails() : _reminderNotificationDetails();

    final weekday = _weekdayForAlarm(model.alarmType);
    final scheduled = weekday != null
        ? _nextInstanceOfWeekdayTime(weekday, model.time.hour, model.time.minute)
        : _nextInstanceOfTime(model.time.hour, model.time.minute);

    await _plugin.zonedSchedule(
      id,
      'زاد المؤمن',
      model.title.isNotEmpty ? model.title : _defaultBodyFor(model.alarmType),
      scheduled,
      details,
      androidScheduleMode: scheduleMode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: weekday != null
          ? DateTimeComponents.dayOfWeekAndTime
          : DateTimeComponents.time,
    );
  }

  Future<void> _scheduleRepeatedAlarm(
    int id,
    RepeatedAlarmModel model,
    AndroidScheduleMode scheduleMode,
  ) async {
    if (model.repeatAlarmType == RepeatAlarmType.none) {
      await _plugin.cancel(id);
      return;
    }

    final interval = model.repeatAlarmType == RepeatAlarmType.rare
        ? RepeatInterval.daily
        : RepeatInterval.hourly;

    await _plugin.periodicallyShow(
      id,
      'زاد المؤمن',
      model.title.isNotEmpty ? model.title : 'ألا بذكر الله تطمئن القلوب',
      interval,
      _reminderNotificationDetails(),
      androidScheduleMode: scheduleMode,
    );
  }

  NotificationDetails _adhanNotificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _adhanChannelId,
        _adhanChannelName,
        channelDescription: _adhanChannelDesc,
        importance: Importance.max,
        priority: Priority.max,
        sound: RawResourceAndroidNotificationSound('adhan_madina'),
        playSound: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        fullScreenIntent: true,
        actions: <AndroidNotificationAction>[
          AndroidNotificationAction(
            'stop_adhan',
            'إيقاف الأذان',
            cancelNotification: true,
          ),
        ],
      ),
      iOS: DarwinNotificationDetails(presentSound: true),
    );
  }

  NotificationDetails _reminderNotificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _reminderChannelId,
        _reminderChannelName,
        channelDescription: _reminderChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
        sound: RawResourceAndroidNotificationSound('notification'),
        playSound: true,
        visibility: NotificationVisibility.public,
      ),
      iOS: DarwinNotificationDetails(presentSound: true),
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

  String _defaultBodyFor(AlarmType type) {
    switch (type) {
      case AlarmType.morningAzkar:
        return 'حان وقت أذكار الصباح';
      case AlarmType.eveningAzkar:
        return 'حان وقت أذكار المساء';
      case AlarmType.quranPageEveryDay:
        return 'وِردك اليومي من القرآن الكريم';
      case AlarmType.quranKahfSure:
        return 'لا تنسَ قراءة سورة الكهف يوم الجمعة';
      case AlarmType.mondayFasting:
        return 'تذكير بصيام يوم الإثنين';
      case AlarmType.thursdayFasting:
        return 'تذكير بصيام يوم الخميس';
      case AlarmType.hadith:
        return 'حديث شريف اليوم في زاد المؤمن';
      case AlarmType.duaPhalastine:
        return 'اللهم انصر إخواننا وفرّج كربهم';
      default:
        return 'تنبيه من تطبيق زاد المؤمن';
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
