import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/features/pray_times/data/models/current_day_pray_detailes_model.dart';
import 'package:zad_almumin/features/pray_times/data/models/time.dart';

/// Controls the persistent Android notification-shade prayer widget ("البرداية")
/// backed by native [PrayerBarService].
class PrayerBarHelper {
  PrayerBarHelper._();

  static const MethodChannel _channel = MethodChannel('com.ahmet.zad_almumin/prayer_bar');

  static const List<String> _hijriMonthsAr = [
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
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      if (enabled && dayModel != null && _hasValidTimes(dayModel)) {
        await syncPrayerBar(dayModel, forceEnabled: true);
        return;
      }
      await _channel.invokeMethod('setEnabled', {'enabled': enabled});
    } catch (_) {}
  }

  static Future<void> syncPrayerBar(
    CurrentDayPrayDetailesModel dayModel, {
    bool? forceEnabled,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    if (!_hasValidTimes(dayModel)) return;
    try {
      final args = <String, dynamic>{
        'fajr': _formatHHmm(dayModel.fajrTimeModel.time),
        'duhr': _formatHHmm(dayModel.duhrTimeModel.time),
        'asr': _formatHHmm(dayModel.asrTimeModel.time),
        'maghrib': _formatHHmm(dayModel.maghripTimeModel.time),
        'isha': _formatHHmm(dayModel.ishaTimeModel.time),
        'hijri': formatArabicHijriDate(dayModel.hijriDate),
      };
      if (forceEnabled != null) {
        args['enabled'] = forceEnabled;
      }
      await _channel.invokeMethod('updateAndStart', args);
    } catch (_) {}
  }

  /// Converts `"09-07-1448"` or `"9/7/1448"` into `"٩ رجب ١٤٤٨ هـ"`.
  static String formatArabicHijriDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final parts = trimmed.split(RegExp(r'[-/]'));
    if (parts.length != 3) return trimmed;

    final day = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final year = int.tryParse(parts[2]);
    if (day == null || month == null || year == null) return trimmed;
    if (month < 1 || month > 12) return trimmed;

    final monthName = _hijriMonthsAr[month - 1];
    return '${day.arabicNumber} $monthName ${year.arabicNumber} هـ';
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
