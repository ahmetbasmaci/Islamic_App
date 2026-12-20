import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:zad_almumin/config/local/l10n.dart';

/// Ensures `JustAudioBackground.init()` runs once before any `just_audio.AudioPlayer`
/// is created, without blocking cold startup before `runApp()`.
class BackgroundAudioBootstrap {
  BackgroundAudioBootstrap._();

  static Future<void>? _initFuture;
  static bool _initialized = false;

  static Future<void> ensureInitialized() {
    if (_initialized || kIsWeb || !(Platform.isAndroid || Platform.isIOS || Platform.isMacOS)) {
      return Future.value();
    }
    return _initFuture ??= _init();
  }

  static String _resolveChannelName() {
    try {
      return AppStrings.current.quranRecitationChannelName;
    } catch (_) {
      return 'Quran recitation';
    }
  }

  static Future<void> _init() async {
    try {
      await JustAudioBackground.init(
        androidNotificationChannelId: 'com.ahmet.zad_almumin.channel.audio',
        androidNotificationChannelName: _resolveChannelName(),
        androidNotificationIcon: 'drawable/ic_stat_zad_almumin',
        androidNotificationOngoing: true,
        androidStopForegroundOnPause: true,
      );
      _initialized = true;
    } catch (_) {
      // Safe fallback in headless unit-test environments without platform channels
      _initialized = true;
    }
  }
}
