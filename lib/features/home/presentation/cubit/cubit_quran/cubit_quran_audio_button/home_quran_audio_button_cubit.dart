import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../../../config/local/l10n.dart';
import '../../../../../../core/utils/enums/enums.dart';
import '../../../../../../core/utils/params/params.dart';
import '../../../../../quran/quran.dart';
import '../../../../home.dart';
part 'home_quran_audio_button_state.dart';

class HomeQuranAudioButtonCubit extends Cubit<HomeQuranAudioButtonState> {
  final HomeCardPlayPauseSingleAudioUseCase _playPauseSingleAudioUseCase;

  HomeQuranAudioButtonCubit({
    required HomeCardPlayPauseSingleAudioUseCase playPauseSingleAudioUseCase,
    required CheckIfAyahDownloadedBeforeUseCase checkIfAyahDownloadedBeforeUsecase,
    required DownloadReaderAyahUseCase downloadReaderAyahUseCase,
  })  : _playPauseSingleAudioUseCase = playPauseSingleAudioUseCase,
        super(HomeQuranAudioButtonPausingState());

  Future<bool> playPause({
    required QuranCardModel quranCardModel,
    required QuranReader quranReader,
    required Function onComplate,
  }) async {
    if (quranCardModel.surahNumber <= 0 || quranCardModel.ayahNumber <= 0) {
      emit(HomeQuranAudioButtonFieldState(AppStrings.current.appHomeAudioWaitForAyah));
      return false;
    }

    final wasPlaying = state is HomeQuranAudioButtonPlayingState;
    if (!wasPlaying) {
      emit(const HomeQuranAudioButtonLoadingState(downloadValue: 0.4));
    }

    final result = await _playPauseSingleAudioUseCase.call(
      PlayAudioParams(
        ayahs: quranCardModel,
        quranReader: quranReader,
        onComplated: () => _onAudioComplated(onComplate),
      ),
    );

    if (isClosed) return false;

    bool startedPlaying = false;
    result.fold(
      (failure) {
        emit(HomeQuranAudioButtonFieldState(failure.message));
        emit(HomeQuranAudioButtonPausingState());
      },
      (isNowPlaying) {
        startedPlaying = isNowPlaying;
        emit(
          isNowPlaying
              ? HomeQuranAudioButtonPlayingState()
              : HomeQuranAudioButtonPausingState(),
        );
      },
    );
    return startedPlaying;
  }

  void pause() {
    if (!isClosed) emit(HomeQuranAudioButtonPausingState());
  }

  void _onAudioComplated(Function onComplate) {
    if (!isClosed) emit(HomeQuranAudioButtonPausingState());
    onComplate();
  }
}
