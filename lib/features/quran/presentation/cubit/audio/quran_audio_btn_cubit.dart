import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/src/injection_container.dart';
import '../../../../../../core/utils/enums/enums.dart';
import '../../../../../../core/utils/params/params.dart';
import '../../../quran.dart';
part 'quran_audio_btn_state.dart';

class QuranAudioButtonCubit extends Cubit<QuranAudioButtonState> {
  final QuranPlayPauseAudioUseCase _playPauseAudioUseCase;
  final QuranStopAudioUseCase _stopAudioUseCase;
  final CheckIfSurahDownloadedBeforeUseCase _checkIfSurahDownloadedBeforeUsecase;
  final DownloadReaderSurahUseCase _downloadReaderSurahUseCase;

  QuranAudioButtonCubit({
    required QuranPlayPauseAudioUseCase playPauseAudioUseCase,
    required QuranStopAudioUseCase stopAudioUseCase,
    required CheckIfSurahDownloadedBeforeUseCase checkIfSurahDownloadedBeforeUsecase,
    required DownloadReaderSurahUseCase downloadReaderSurahUseCase,
  })  : _downloadReaderSurahUseCase = downloadReaderSurahUseCase,
        _checkIfSurahDownloadedBeforeUsecase = checkIfSurahDownloadedBeforeUsecase,
        _stopAudioUseCase = stopAudioUseCase,
        _playPauseAudioUseCase = playPauseAudioUseCase,
        super(QuranAudioButtonStopedState());

  int currentAyahRepeatCount = 0;
  int currentAllPartRepeatCount = 0;
  Ayah? activeAyah;
  QuranReader? activeReader;

  void updateActiveAyah(Ayah ayah) {
    activeAyah = ayah;
    if (state is QuranAudioButtonPlayingState) {
      emit(QuranAudioButtonPlayingState(activeAyahKey: ayah.surahNumber * 1000 + ayah.number));
    }
  }

  Future<void> toggleCurrentPlayback() async {
    final isNowPlaying = await GetItManager.instance.audioPlayer.togglePlayPauseCurrent();
    emit(
      isNowPlaying
          ? QuranAudioButtonPlayingState(
              activeAyahKey: activeAyah == null ? null : activeAyah!.surahNumber * 1000 + activeAyah!.number,
            )
          : QuranAudioButtonPausingState(),
    );
  }

  Future<void> skipNext() async {
    await GetItManager.instance.audioPlayer.skipToNext();
  }

  Future<void> skipPrevious() async {
    await GetItManager.instance.audioPlayer.skipToPrevious();
  }

  Future<void> playPause({
    required List<Ayah> ayahs,
    required int startAyahIndex,
    required QuranReader quranReader,
    required void Function(Ayah complatedAyah, bool partEnded) onComplate,
  }) async {
    if (ayahs.isEmpty) return;

    activeAyah = ayahs[startAyahIndex.clamp(0, ayahs.length - 1)];
    activeReader = quranReader;

    // Supports both offline downloaded surahs and instant online streaming seamlessly.
    _callPlyPauseMethod(
      ayahs: ayahs,
      startAyahIndex: startAyahIndex,
      quranReader: quranReader,
      onComplate: onComplate,
    );
  }

  Future<void> downloadSurahOffline({
    required int surahNumber,
    required QuranReader quranReader,
  }) async {
    final alreadyDownloaded = await _checkIfFileDownloaded(surahNumber, quranReader);
    if (alreadyDownloaded) return;

    final result = await _downloadReaderSurahUseCase
        .call(DownloadSurahParams(surahNumber: surahNumber, quranReader: quranReader));
    result.fold(
      (l) => emit(QuranAudioButtonFieldState(l.message)),
      (downloadStream) async {
        await for (final value in downloadStream) {
          emit(QuranAudioButtonLoadingState(downloadValue: value));
        }
        emit(QuranAudioButtonStopedState());
      },
    );
  }

  Future<void> stop() async {
    activeAyah = null;
    emit(QuranAudioButtonStopedState());
    try {
      await _stopAudioUseCase.call(NoParams());
    } catch (_) {
      // Keep UI cleanly dismissed even if underlying audio player was already stopped.
    }
  }

  void onComplated({required Function onCmplated, required bool partEnded}) async {
    onCmplated.call();
    if (partEnded) {
      stop();
    }
  }

  Future<bool> _checkIfFileDownloaded(int surahNumber, QuranReader quranReader) async {
    bool fileDownloaded = false;
    var resultCheckSurahIdDownload = await _checkIfSurahDownloadedBeforeUsecase
        .call(CheckIfSurahDownloadedBeforeParams(surahNumber: surahNumber, quranReader: quranReader));

    resultCheckSurahIdDownload.fold(
      (l) => emit(QuranAudioButtonFieldState(l.message)),
      (isDownloaded) => fileDownloaded = isDownloaded,
    );

    return fileDownloaded;
  }

  void _callPlyPauseMethod({
    required List<Ayah> ayahs,
    required int startAyahIndex,
    required QuranReader quranReader,
    required void Function(Ayah complatedAyah, bool partEnded) onComplate,
  }) async {
    var result = await _playPauseAudioUseCase.call(
      PlayMultibleAudioParams(
          ayahs: ayahs,
          startAyahIndex: startAyahIndex,
          quranReader: quranReader,
          onComplated: (Ayah complatedAyah, bool partEnded) {
            onComplated(
              onCmplated: () => onComplate(complatedAyah, partEnded),
              partEnded: partEnded,
            );
          }),
    );

    result.fold(
      (l) {
        emit(QuranAudioButtonFieldState(l.message));
      },
      (isNowPlaying) => emit(
        isNowPlaying
            ? QuranAudioButtonPlayingState(
                activeAyahKey: activeAyah == null ? null : activeAyah!.surahNumber * 1000 + activeAyah!.number,
              )
            : QuranAudioButtonPausingState(),
      ),
    );
  }


}
