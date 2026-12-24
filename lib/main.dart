import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_storage/get_storage.dart';

import 'core/helpers/printer_helper.dart';
import 'core/packages/audio_manager/background_audio_bootstrap.dart';
import 'src/app.dart';
import 'src/bloc_observer.dart';
import 'src/injection_container.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GetStorage.init();
  Bloc.observer = AppBlocObserver();

  // Pure synchronous DI registration (~1ms) so first Mushaf frame renders immediately.
  GetItManager.instance.initSync();

  runApp(const App());

  // Defer heavy I/O, JSON isolate parsing, timezone DB, and Firebase after first frame.
  unawaited(_initDeferredServices());
}

Future<void> _initDeferredServices() async {
  unawaited(BackgroundAudioBootstrap.ensureInitialized());
  unawaited(GetItManager.instance.warmUpBackgroundData());

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
    await FirebaseAppCheck.instance.activate(
      androidProvider: kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
      appleProvider: kDebugMode ? AppleProvider.debug : AppleProvider.appAttestWithDeviceCheckFallback,
    );
  } catch (e) {
    PrinterHelper.printError('Firebase init skipped/failed: $e');
  }
}
