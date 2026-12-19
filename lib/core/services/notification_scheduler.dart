import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../../features/alarm/data/models/alarm_model.dart';
import '../../features/pray_times/data/models/current_day_pray_detailes_model.dart';
import '../helpers/printer_helper.dart';
import '../utils/enums/enums.dart';

abstract class INotificationScheduler {
  Future<void> init();
  Future<void> syncAlarm(AlarmModel alarmModel);
  Future<void> scheduleDailyPrayerAlarms(CurrentDayPrayDetailesModel dayModel);
  Future<void> cancelAlarm(AlarmType alarmType);
}

class LocalNotificationScheduler implements INotificationScheduler {
  static const String _adhanChannelId = 'zad_almumin_adhan_channel';
  static const String _adhanChannelName = 'تنبيهات الأذان';
  static const String _reminderChannelId = 'zad_almumin_reminders_channel';
  static const String _reminderChannelName = 'أذكار وتنبيهات زاد المؤمن';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _permissionRequested = false;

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

      await _plugin.initialize(settings);
      _initialized = true;
    } catch (e) {
      PrinterHelper.printError('Notification init failed: $e');
    }
  }

  Future<void> _ensurePermissionRequested() async {
    if (_permissionRequested || kIsWeb) return;
    _permissionRequested = true;
    try {
      if (Platform.isAndroid) {
        final androidImpl = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        await androidImpl?.requestNotificationsPermission();
      } else if (Platform.isIOS) {
        final iosImpl = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        await iosImpl?.requestPermissions(alert: true, badge: true, sound: true);
      }
    } catch (e) {
      PrinterHelper.printError('Notification permission request failed: $e');
    }
  }

  @override
  Future<void> cancelAlarm(AlarmType alarmType) async {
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

    await _ensurePermissionRequested();

    try {
      if (alarmModel is PeriodicAlarmModel) {
        await _schedulePeriodicAlarm(id, alarmModel);
      } else if (alarmModel is RepeatedAlarmModel) {
        await _scheduleRepeatedAlarm(id, alarmModel);
      }
    } catch (e) {
      PrinterHelper.printError('Schedule alarm failed (${alarmModel.alarmType}): $e');
    }
  }

  @override
  Future<void> scheduleDailyPrayerAlarms(CurrentDayPrayDetailesModel dayModel) async {
    await init();
    if (!_initialized) return;
    await _ensurePermissionRequested();

    final prayers = [
      (AlarmType.fajrAdhan, 'حان الآن موعد أذان الفجر', dayModel.fajrTimeModel.time),
      (AlarmType.duhrAdhan, 'حان الآن موعد أذان الظهر', dayModel.duhrTimeModel.time),
      (AlarmType.asrAdhan, 'حان الآن موعد أذان العصر', dayModel.asrTimeModel.time),
      (AlarmType.maghribAdhan, 'حان الآن موعد أذان المغرب', dayModel.maghripTimeModel.time),
      (AlarmType.ishaAdhan, 'حان الآن موعد أذان العشاء', dayModel.ishaTimeModel.time),
    ];

    for (final (type, title, time) in prayers) {
      if (time.hour == 0 && time.minute == 0) continue;
      final scheduled = _nextInstanceOfTime(time.hour, time.minute);
      try {
        await _plugin.zonedSchedule(
          _notificationId(type),
          'زاد المؤمن',
          title,
          scheduled,
          _adhanNotificationDetails(),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      } catch (e) {
        PrinterHelper.printError('Prayer alarm schedule error ($type): $e');
      }
    }
  }

  Future<void> _schedulePeriodicAlarm(int id, PeriodicAlarmModel model) async {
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
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: weekday != null
          ? DateTimeComponents.dayOfWeekAndTime
          : DateTimeComponents.time,
    );
  }

  Future<void> _scheduleRepeatedAlarm(int id, RepeatedAlarmModel model) async {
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
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  NotificationDetails _adhanNotificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _adhanChannelId,
        _adhanChannelName,
        importance: Importance.max,
        priority: Priority.high,
        sound: RawResourceAndroidNotificationSound('adhan_madina'),
        playSound: true,
      ),
      iOS: DarwinNotificationDetails(presentSound: true),
    );
  }

  NotificationDetails _reminderNotificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _reminderChannelId,
        _reminderChannelName,
        importance: Importance.high,
        priority: Priority.defaultPriority,
        sound: RawResourceAndroidNotificationSound('notification'),
        playSound: true,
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
    if (scheduled.isBefore(now)) {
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
