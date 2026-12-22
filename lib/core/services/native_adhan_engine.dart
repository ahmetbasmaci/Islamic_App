import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Native Android bridge to [AdhanPlaybackService] and [AdhanAlarmScheduler].
///
/// Plays Adhan directly via Android `MediaPlayer` inside a `mediaPlayback`
/// ForegroundService so OEM notification-channel restrictions (MIUI 12/12.5,
/// Samsung One UI, Huawei EMUI, Oppo ColorOS, Vivo FuntouchOS) can never
/// silence the Adhan.
class NativeAdhanEngine {
  NativeAdhanEngine._();

  static const MethodChannel _channel =
      MethodChannel('com.ahmet.zad_almumin/adhan_engine');

  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  static Future<void> ensureAdhanChannel() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('ensureAdhanChannel');
    } catch (_) {}
  }

  static Future<bool> scheduleDailyAdhan({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    required String rawName,
    required String stopLabel,
  }) async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('scheduleDailyAdhan', {
            'id': id,
            'hour': hour,
            'minute': minute,
            'title': title,
            'body': body,
            'rawName': rawName,
            'stopLabel': stopLabel,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> scheduleTestAdhan({
    required int id,
    required int delaySeconds,
    required String title,
    required String body,
    required String rawName,
    required String stopLabel,
  }) async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('scheduleTestAdhan', {
            'id': id,
            'delaySeconds': delaySeconds,
            'title': title,
            'body': body,
            'rawName': rawName,
            'stopLabel': stopLabel,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> playAdhanNow({
    required int id,
    required String title,
    required String body,
    required String rawName,
    required String stopLabel,
  }) async {
    if (!isSupported) return false;
    try {
      return await _channel.invokeMethod<bool>('playAdhanNow', {
            'id': id,
            'title': title,
            'body': body,
            'rawName': rawName,
            'stopLabel': stopLabel,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> stopAdhan() async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('stopAdhan');
    } catch (_) {}
  }

  static Future<void> cancelAdhan(int id) async {
    if (!isSupported) return;
    try {
      await _channel.invokeMethod('cancelAdhan', {'id': id});
    } catch (_) {}
  }
}
