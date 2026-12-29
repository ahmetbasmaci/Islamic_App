import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../../helpers/printer_helper.dart';

/// Coordinates deferred Firebase & App Check initialization so callers such as
/// Tafseer downloads never race ahead of `Firebase.initializeApp()` or
/// `FirebaseAppCheck.instance.activate(...)`.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static Completer<void>? _completer;
  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static Future<void> ensureInitialized() {
    if (_initialized) return Future<void>.value();
    if (_completer != null) return _completer!.future;
    final completer = Completer<void>();
    _completer = completer;
    _initInternal(completer);
    return completer.future;
  }

  static Future<void> _initInternal(Completer<void> completer) async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      await FirebaseAppCheck.instance.activate(
        androidProvider:
            kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
        appleProvider: kDebugMode
            ? AppleProvider.debug
            : AppleProvider.appAttestWithDeviceCheckFallback,
      );
      _initialized = true;
    } catch (e) {
      PrinterHelper.printError('Firebase init skipped/failed: $e');
    } finally {
      if (!completer.isCompleted) {
        completer.complete();
      }
      _completer = null;
    }
  }
}
