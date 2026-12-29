import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/core/services/native_adhan_engine.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';
import 'package:zad_almumin/src/injection_container.dart';

class NotificationSoundHealth {
  final bool notificationsEnabled;
  final bool channelsMuted;
  final String? mutedChannelId;
  final bool alarmVolumeZero;
  final bool notificationVolumeZero;
  final bool allVolumesZero;

  const NotificationSoundHealth({
    required this.notificationsEnabled,
    required this.channelsMuted,
    required this.mutedChannelId,
    required this.alarmVolumeZero,
    required this.notificationVolumeZero,
    required this.allVolumesZero,
  });

  static const healthy = NotificationSoundHealth(
    notificationsEnabled: true,
    channelsMuted: false,
    mutedChannelId: null,
    alarmVolumeZero: false,
    notificationVolumeZero: false,
    allVolumesZero: false,
  );

  bool get needsUserAttention => channelsMuted || allVolumesZero;
}

class AdhanReadinessStatus {
  final bool notificationsReady;
  final bool batteryExempt;
  final bool autostartReady;
  final bool dndAccessReady;
  final bool isXiaomi;

  const AdhanReadinessStatus({
    required this.notificationsReady,
    required this.batteryExempt,
    required this.autostartReady,
    this.dndAccessReady = true,
    required this.isXiaomi,
  });

  int get completedCount =>
      (notificationsReady ? 1 : 0) +
      (batteryExempt ? 1 : 0) +
      (autostartReady ? 1 : 0) +
      (dndAccessReady ? 1 : 0);

  int get totalCount => 4;

  bool get allCompleted => completedCount == totalCount;
}

/// Native helper for Android/Xiaomi HyperOS battery optimization, autostart,
/// notification settings, and 3-step Adhan readiness verification.
class DevicePowerHelper {
  DevicePowerHelper._();

  static const MethodChannel _channel = MethodChannel('com.ahmet.zad_almumin/device_power');

  static Future<bool> isIgnoringBatteryOptimizations() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      return await _channel.invokeMethod<bool>('isIgnoringBatteryOptimizations') ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<bool> isXiaomiDevice() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isXiaomiDevice') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Checks MIUI/HyperOS OP_AUTO_START (10008) natively when readable,
  /// falling back to the user's confirmed flag on restricted OS builds.
  static Future<bool> isAutostartEnabled() async {
    if (kIsWeb || !Platform.isAndroid) return true;
    try {
      final nativeResult = await _channel.invokeMethod<bool?>('checkXiaomiAutostart');
      if (nativeResult != null) {
        return nativeResult;
      }
    } catch (_) {}

    final xiaomi = await isXiaomiDevice();
    if (!xiaomi) return true;
    return GetItManager.instance.localStorage
            .read<bool>(AppStorageKeys.xiaomiAutostartConfirmed) ??
        false;
  }

  static Future<void> setAutostartConfirmed(bool confirmed) async {
    await GetItManager.instance.localStorage.write(
      AppStorageKeys.xiaomiAutostartConfirmed,
      confirmed,
    );
  }

  static Future<AdhanReadinessStatus> evaluateAdhanReadiness({
    required bool notificationsReady,
  }) async {
    final battery = await isIgnoringBatteryOptimizations();
    final xiaomi = await isXiaomiDevice();
    final autostart = await isAutostartEnabled();
    final dnd = await NativeAdhanEngine.isDndAccessGranted();
    return AdhanReadinessStatus(
      notificationsReady: notificationsReady,
      batteryExempt: battery,
      autostartReady: autostart,
      dndAccessReady: dnd,
      isXiaomi: xiaomi,
    );
  }

  static Future<void> requestIgnoreBatteryOptimizations() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }

  static Future<void> openXiaomiAutostartSettings() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openXiaomiAutostartSettings');
    } catch (_) {}
  }

  static Future<void> openNotificationSettings() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openNotificationSettings');
    } catch (_) {}
  }

  static Future<void> openChannelSettings(String? channelId) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openChannelSettings', {
        'channelId': channelId ?? '',
      });
    } catch (_) {
      await openNotificationSettings();
    }
  }

  static Future<NotificationSoundHealth> checkNotificationSoundHealth() async {
    if (kIsWeb || !Platform.isAndroid) return NotificationSoundHealth.healthy;
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'checkNotificationSoundHealth',
      );
      if (raw == null) return NotificationSoundHealth.healthy;
      return NotificationSoundHealth(
        notificationsEnabled: raw['notificationsEnabled'] as bool? ?? true,
        channelsMuted: raw['channelsMuted'] as bool? ?? false,
        mutedChannelId: raw['mutedChannelId'] as String?,
        alarmVolumeZero: raw['alarmVolumeZero'] as bool? ?? false,
        notificationVolumeZero: raw['notificationVolumeZero'] as bool? ?? false,
        allVolumesZero: raw['allVolumesZero'] as bool? ?? false,
      );
    } catch (_) {
      return NotificationSoundHealth.healthy;
    }
  }

  static Future<void> openExactAlarmSettings() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openExactAlarmSettings');
    } catch (_) {}
  }

  /// Returns the OS IANA timezone identifier (e.g. `Europe/Istanbul`) on both
  /// Android and iOS so scheduled alarms stay DST-safe.
  static Future<String?> getDeviceTimeZone() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return null;
    try {
      final id = await _channel.invokeMethod<String>('getDeviceTimeZone');
      return (id != null && id.trim().isNotEmpty) ? id.trim() : null;
    } catch (_) {
      return null;
    }
  }

  /// Opens the device's default email app pre-filled with recipient, subject, and body.
  static Future<bool> openEmailComposer({
    required String to,
    required String subject,
    required String body,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('openEmailComposer', {
            'to': to,
            'subject': subject,
            'body': body,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
