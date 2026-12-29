import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/services/hijri_calendar_service.dart';
import 'package:zad_almumin/core/utils/resources/app_constants.dart';
import 'package:zad_almumin/features/pray_times/data/models/current_day_pray_detailes_model.dart';
import 'package:zad_almumin/features/pray_times/data/models/praies_in_day_model.dart';
import 'package:zad_almumin/features/pray_times/data/models/time.dart';

/// Controls the persistent Android notification-shade prayer widget ("البرداية")
/// backed by native [PrayerBarService].
class PrayerBarHelper {
  PrayerBarHelper._();

  static const MethodChannel _channel = MethodChannel('com.ahmet.zad_almumin/prayer_bar');

  static Future<bool> isEnabled() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isEnabled') ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setEnabled(
    bool enabled, {
    CurrentDayPrayDetailesModel? dayModel,
    String? localeCode,
    AppStrings? strings,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      if (enabled && dayModel != null && _hasValidTimes(dayModel)) {
        await syncPrayerBar(
          dayModel,
          forceEnabled: true,
          localeCode: localeCode,
          strings: strings,
        );
        return;
      }
      await _channel.invokeMethod('setEnabled', {'enabled': enabled});
    } catch (_) {}
  }

  static Future<void> syncPrayerBar(
    CurrentDayPrayDetailesModel dayModel, {
    bool? forceEnabled,
    String? localeCode,
    AppStrings? strings,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    if (!_hasValidTimes(dayModel)) return;
    try {
      final resolvedLocale = localeCode ?? _tryCurrentLocaleCode();
      final resolvedStrings = strings ?? _tryAppStrings();
      final args = <String, dynamic>{
        'fajr': _formatHHmm(dayModel.fajrTimeModel.time),
        'sunrise': _formatHHmm(dayModel.sunTimeModel.time),
        'duhr': _formatHHmm(dayModel.duhrTimeModel.time),
        'asr': _formatHHmm(dayModel.asrTimeModel.time),
        'maghrib': _formatHHmm(dayModel.maghripTimeModel.time),
        'isha': _formatHHmm(dayModel.ishaTimeModel.time),
        'hijri': formatHijriDate(
          dayModel.hijriDate,
          localeCode: resolvedLocale,
          strings: resolvedStrings,
        ),
        'locale': resolvedLocale,
      };
      if (forceEnabled != null) {
        args['enabled'] = forceEnabled;
      }
      await _channel.invokeMethod('updateAndStart', args);
    } catch (_) {}
  }

  /// Persists a 30-day rolling offline prayer calendar into native Android
  /// [PrayerScheduleCalendarStore] so the notification bar, home widget,
  /// daily Adhan alarms, and auto-mute remain 100% accurate offline for 30 days.
  static Future<void> sync30DayOfflineCalendar(
    Map<String, PraiesInDayModel> calendarDays, {
    String? localeCode,
    AppStrings? strings,
  }) async {
    if (kIsWeb || !Platform.isAndroid || calendarDays.isEmpty) return;
    try {
      final resolvedLocale = localeCode ?? _tryCurrentLocaleCode();
      final resolvedStrings = strings ?? _tryAppStrings();
      final payload = <String, Map<String, String>>{};
      calendarDays.forEach((isoDateKey, day) {
        payload[isoDateKey] = {
          'fajr': _normalizeHHmm(day.fajrTime),
          'sunrise': _normalizeHHmm(day.sunTime),
          'duhr': _normalizeHHmm(day.duhrTime),
          'asr': _normalizeHHmm(day.asrTime),
          'maghrib': _normalizeHHmm(day.maghribTime),
          'isha': _normalizeHHmm(day.ishaTime),
          'hijri': formatHijriDate(
            day.hijriDate,
            localeCode: resolvedLocale,
            strings: resolvedStrings,
          ),
        };
      });
      await _channel.invokeMethod('savePrayerCalendar', {
        'daysJson': jsonEncode(payload),
      });
    } catch (_) {}
  }

  static String _normalizeHHmm(String raw) {
    final parts = raw.trim().split(':');
    if (parts.length < 2) return raw.trim();
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  /// Converts `"09-07-1448"` or `"9/7/1448"` into `"٩ رجب ١٤٤٨ هـ"` (Arabic by default)
  /// or the localized equivalent when [localeCode] / [strings] is provided.
  static String formatArabicHijriDate(
    String raw, {
    String localeCode = 'ar',
    AppStrings? strings,
  }) =>
      formatHijriDate(raw, localeCode: localeCode, strings: strings);

  static String formatHijriDate(
    String raw, {
    String localeCode = 'ar',
    AppStrings? strings,
  }) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final parts = trimmed.split(RegExp(r'[-/]'));
    if (parts.length != 3) return trimmed;

    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return trimmed;
    if (month < 1 || month > 12) return trimmed;

    final monthName = HijriCalendarService.monthName(
      month,
      localeCode: localeCode,
      strings: strings,
    );
    final dayStr = day.localizedNumber(localeCode);
    final yearStr = year.localizedNumber(localeCode);
    if (strings != null) {
      return strings.prayerHijriFullDate(dayStr, monthName, yearStr);
    }
    final era = localeCode == 'tr'
        ? 'H'
        : localeCode == 'en'
            ? 'AH'
            : 'هـ';
    return '$dayStr $monthName $yearStr $era';
  }

  static String _tryCurrentLocaleCode() {
    try {
      final ctx = AppConstants.navigatorKey.currentContext;
      if (ctx != null) {
        return Localizations.localeOf(ctx).languageCode;
      }
    } catch (_) {}
    return 'ar';
  }

  static AppStrings? _tryAppStrings() {
    try {
      final ctx = AppConstants.navigatorKey.currentContext;
      if (ctx != null) {
        return AppStrings.maybeOf(ctx);
      }
    } catch (_) {}
    return null;
  }

  static bool _hasValidTimes(CurrentDayPrayDetailesModel day) {
    return !(day.fajrTimeModel.time.hour == 0 &&
        day.fajrTimeModel.time.minute == 0 &&
        day.duhrTimeModel.time.hour == 0 &&
        day.duhrTimeModel.time.minute == 0);
  }

  static String _formatHHmm(Time time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
