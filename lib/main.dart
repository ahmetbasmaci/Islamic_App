import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_storage/get_storage.dart';

import 'core/packages/audio_manager/background_audio_bootstrap.dart';
import 'core/utils/firebase/firebase_bootstrap.dart';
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
  unawaited(FirebaseBootstrap.ensureInitialized());
}
