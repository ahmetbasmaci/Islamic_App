import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../../../core/utils/params/params.dart';
import '../../../../home.dart';

part 'home_quran_audio_progress_state.dart';

class HomeQuranAudioProgressCubit extends Cubit<HomeQuranAudioProgressState> {
  final HomeCardAudioPorgressUseCase homeCardAudioPorgressUseCase;
  StreamSubscription<Duration>? _positionSub;

  HomeQuranAudioProgressCubit({required this.homeCardAudioPorgressUseCase})
      : super(const HomeQuranAudioProgressState(duration: Duration.zero, position: Duration.zero));

  Future<void> updatePorgress() async {
    await _positionSub?.cancel();
    _positionSub = null;

    final result = await homeCardAudioPorgressUseCase.call(NoParams());
    if (isClosed) return;

    result.fold(
      (l) {
        if (!isClosed) emit(HomeQuranAudioProgressErrorState(l.message));
      },
      (audioStreamModel) {
        _positionSub = audioStreamModel.position.listen((event) {
          if (isClosed) return;
          emit(HomeQuranAudioProgressState(
            duration: audioStreamModel.duration,
            position: event,
          ));
        });
      },
    );
  }

  @override
  Future<void> close() async {
    await _positionSub?.cancel();
    _positionSub = null;
    return super.close();
  }
}
