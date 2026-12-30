import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../features/pray_times/data/models/current_day_pray_detailes_model.dart';
import '../../features/pray_times/data/models/time.dart';
import 'hijri_calendar_service.dart';
import 'prayer_bar_helper.dart';

/// Safe bridge from Flutter to iOS WidgetKit & Live Activities (`UserDefaults`
/// App Group `group.com.ahmet.zadalmumin`). Complete no-op on Android/Web, and
/// gracefully swallows missing-extension errors so signed builds remain safe
/// even before the WidgetKit target is enabled in Xcode / Apple Developer Portal.
class IosWidgetBridge {
  IosWidgetBridge._();

  static const MethodChannel _channel =
      MethodChannel('com.ahmet.zad_almumin/ios_widget');

  static Future<void> syncPrayerSnapshot({
    required CurrentDayPrayDetailesModel dayModel,
    String localeCode = 'ar',
    String? nextPrayerName,
    String? cityLabel,
    int? khatmahPercent,
    int? khatmahNextPage,
  }) async {
    if (kIsWeb || !Platform.isIOS) return;
    if (dayModel.fajrTimeModel.time.hour == 0 &&
        dayModel.fajrTimeModel.time.minute == 0 &&
        dayModel.duhrTimeModel.time.hour == 0 &&
        dayModel.duhrTimeModel.time.minute == 0) {
      return;
    }

    final payload = <String, dynamic>{
      'fajr': _fmt(dayModel.fajrTimeModel.time),
      'sunrise': _fmt(dayModel.sunTimeModel.time),
      'duhr': _fmt(dayModel.duhrTimeModel.time),
      'asr': _fmt(dayModel.asrTimeModel.time),
      'maghrib': _fmt(dayModel.maghripTimeModel.time),
      'isha': _fmt(dayModel.ishaTimeModel.time),
      'hijri': PrayerBarHelper.formatHijriDate(
        dayModel.hijriDate,
        localeCode: localeCode,
      ),
      'hijriRaw': dayModel.hijriDate,
      'locale': localeCode,
      'nextPrayer': nextPrayerName ?? '',
      'cityLabel': cityLabel ?? '',
      if (khatmahPercent != null) 'khatmahPercent': khatmahPercent,
      if (khatmahNextPage != null) 'khatmahNextPage': khatmahNextPage,
      'updatedAtIso': DateTime.now().toIso8601String(),
      'monthNameFallback': HijriCalendarService.monthName(
        DateTime.now().month,
        localeCode: localeCode,
      ),
    };

    try {
      await _channel.invokeMethod('syncPrayerSnapshot', {
        'snapshotJson': jsonEncode(payload),
      });
    } catch (_) {
      // Safe no-op if native handler or extension isn't attached yet.
    }
  }

  /// Merges Khatmah reading progress directly into the existing iOS App Group
  /// snapshot without requiring prayer times to recalculate. Safe no-op on
  /// Android/Web and gracefully ignores missing native extensions.
  static Future<void> syncKhatmahUpdate({
    required int khatmahPercent,
    required int khatmahNextPage,
  }) async {
    if (kIsWeb || !Platform.isIOS) return;
    try {
      await _channel.invokeMethod('updateKhatmahProgress', {
        'khatmahPercent': khatmahPercent.clamp(0, 100),
        'khatmahNextPage': khatmahNextPage.clamp(1, 604),
      });
    } catch (_) {
      // Safe no-op if native handler or extension isn't attached yet.
    }
  }

  static String _fmt(Time t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}
