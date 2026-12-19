import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/src/injection_container.dart';
import '../../../features/home/home.dart';
import '../progress_indicator/progress_indicator.dart';

class AudioPlayPauseButton extends StatelessWidget {
  final bool isSingleAudio;
  final Ayah? startAyah;
  final VoidCallback? onDone;

  const AudioPlayPauseButton.multible({
    super.key,
    this.startAyah,
    this.onDone,
  }) : isSingleAudio = false;

  AudioPlayPauseButton.single({
    super.key,
    this.onDone,
  })  : isSingleAudio = true,
        startAyah = Ayah.empty();

  @override
  Widget build(BuildContext context) {
    return isSingleAudio ? _singleAudioButton(context) : _multiAudioButton(context);
  }

  Widget _singleAudioButton(BuildContext context) {
    return homeQuranAudioButtonCubit(
      child: (stateBtn) {
        return BlocBuilder<HomeQuranCardCubit, HomeQuranCardState>(
          builder: (context, stateCard) {
            return _button(
              isPlaying: stateBtn is HomeQuranAudioButtonPlayingState,
              onPressed: () => _singleAudioButoonPressed(context,stateBtn),
              isLoading: stateBtn is HomeQuranAudioButtonLoadingState,
              downloadValue: stateBtn is HomeQuranAudioButtonLoadingState ? stateBtn.downloadValue : 0,
            );
          },
        );
      },
    );
  }

  Widget homeQuranAudioButtonCubit({required Widget Function(HomeQuranAudioButtonState) child}) {
    return BlocProvider(
      create: (context) => GetItManager.instance.homeQuranAudioButtonCubit,
      child: BlocConsumer<HomeQuranAudioButtonCubit, HomeQuranAudioButtonState>(
        listener: (context, state) {
          if (state is HomeQuranAudioButtonFieldState) {
            ToatsHelper.showError(state.message);
          }
        },
        builder: (context, stateBtn) {
          return child(stateBtn);
        },
      ),
    );
  }

  Widget _multiAudioButton(BuildContext context) {
    //TODO change the progress to be above the buttons and linear insted of circuler
    return BlocBuilder<QuranAudioButtonCubit, QuranAudioButtonState>(
      builder: (context, stateBtn) {
        return BlocBuilder<QuranReaderCubit, QuranReaderState>(
          builder: (context, state) {
            return _button(
              isPlaying: stateBtn is QuranAudioButtonPlayingState,
              onPressed: () => _multibleAudioButoonPressed(context),
              isLoading: stateBtn is QuranAudioButtonLoadingState,
              downloadValue: stateBtn is QuranAudioButtonLoadingState ? stateBtn.downloadValue : 0,
            );
          },
        );
      },
    );
  }

  Widget _button({
    required bool isPlaying,
    required Function onPressed,
    required bool isLoading,
    required double downloadValue,
  }) {
    return IconButton(
      icon: SizedBox(
        width: AppSizes.icon,
        height: AppSizes.icon,
        child: isLoading
            ? DownloadCircularProgressIndicator(downloadValue: downloadValue)
            : AppIcons.animatedPlayPause(isPlaying),
      ),
      onPressed: isLoading ? null : () => onPressed.call(),
    );
  }

  Future<void> _singleAudioButoonPressed(
    BuildContext context,
    HomeQuranAudioButtonState stateBtn,
  ) async {
    final homeQuranCardCubit = context.read<HomeQuranCardCubit>();
    final audioBtnCubit = context.read<HomeQuranAudioButtonCubit>();
    final progressCubit = context.read<HomeQuranAudioProgressCubit>();
    final reader = context.read<QuranReaderCubit>().state.selectedQuranReader;
    final cardState = homeQuranCardCubit.state;
    final quranCardModel =
        cardState is HomeQuranCardLoadedState ? cardState.quranCardModel : QuranCardModel.empty();

    final isNowPlaying = await audioBtnCubit.playPause(
      quranCardModel: quranCardModel,
      quranReader: reader,
      onComplate: () => _onComplateSingleAudio(
        audioBtnCubit: audioBtnCubit,
        homeQuranCardCubit: homeQuranCardCubit,
        quranCardModel: quranCardModel,
      ),
    );
    if (isNowPlaying && !progressCubit.isClosed) {
      progressCubit.updatePorgress();
    }
  }

  void _multibleAudioButoonPressed(BuildContext context) {
    final quranCubit = context.read<QuranCubit>();
    final quranAudioBtn = context.read<QuranAudioButtonCubit>();
    final settings = quranCubit.state.resitationSettings;

    // When triggered from the footer (startAyah == null) while a session is
    // already playing or paused, simply toggle play/pause cleanly.
    if (startAyah == null &&
        (quranAudioBtn.state is QuranAudioButtonPlayingState ||
            quranAudioBtn.state is QuranAudioButtonPausingState)) {
      quranAudioBtn.toggleCurrentPlayback();
      return;
    }

    // Resolve starting ayah:
    //  - If explicitly tapped on a specific ayah (long-press sheet), ALWAYS start at that exact ayah.
    //  - Otherwise (footer button from stopped state), prefer currently selected ayah on this page,
    //    else first ayah on the current page, else recitation settings startAyah.
    Ayah resolvedStart;
    if (startAyah != null && startAyah!.number > 0) {
      resolvedStart = startAyah!;
      quranCubit.updateResitationSettingsStartAyah(resolvedStart);
    } else if (quranCubit.state.selectedAyah.number > 0 &&
        quranCubit.state.selectedAyah.page == quranCubit.state.selectedPageInfo.pageNumber) {
      resolvedStart = quranCubit.state.selectedAyah;
    } else {
      final pageAyahs = quranCubit
          .getAyahsInPage(quranCubit.state.selectedPageInfo.pageNumber)
          .where((a) => !a.isBasmalah || a.surahNumber == 1)
          .toList();
      resolvedStart = pageAyahs.isNotEmpty ? pageAyahs.first : settings.startAyah;
    }

    quranCubit.updateSelectedAyah(resolvedStart);

    final fullSurahAyahs = quranCubit.getSurahByNumber(resolvedStart.surahNumber).ayahs;
    final cleanSurahAyahs = fullSurahAyahs
        .where((element) => !element.isBasmalah || element.surahNumber == 1)
        .toList();

    final endAyahNumber = startAyah == null &&
            settings.endAyah.surahNumber == resolvedStart.surahNumber &&
            settings.endAyah.number >= resolvedStart.number
        ? settings.endAyah.number
        : (cleanSurahAyahs.isNotEmpty ? cleanSurahAyahs.last.number : resolvedStart.number);

    final baseAyahs = cleanSurahAyahs
        .where(
          (element) =>
              element.number >= resolvedStart.number &&
              element.number <= endAyahNumber,
        )
        .toList();

    if (baseAyahs.isEmpty) return;

    // Apply memorization repeat counts (per-ayah repeat and section repeat)
    final ayahRepeat = settings.isUnlimitRepeatAyah
        ? 25
        : settings.repeetAyahCount.clamp(1, 25);
    final sectionRepeat = settings.isUnlimitRepeatAll
        ? 10
        : settings.repeetAllCount.clamp(1, 20);

    final List<Ayah> expandedAyahs;
    final int playStartIndex;
    if (ayahRepeat == 1 && sectionRepeat == 1) {
      // Pass the complete surah list with exact start index so full-surah MP3 playback
      // has every ayah for live highlighting AND character-weighted fallback timing!
      expandedAyahs = cleanSurahAyahs;
      final idx = cleanSurahAyahs.indexWhere((a) => a.number == resolvedStart.number);
      playStartIndex = idx >= 0 ? idx : 0;
    } else {
      expandedAyahs = [];
      for (int s = 0; s < sectionRepeat; s++) {
        for (final ayah in baseAyahs) {
          for (int a = 0; a < ayahRepeat; a++) {
            expandedAyahs.add(ayah);
            if (expandedAyahs.length >= 400) break;
          }
          if (expandedAyahs.length >= 400) break;
        }
        if (expandedAyahs.length >= 400) break;
      }
      playStartIndex = 0;
    }

    quranAudioBtn.playPause(
      ayahs: expandedAyahs,
      startAyahIndex: playStartIndex,
      quranReader: context.read<QuranReaderCubit>().state.selectedQuranReader,
      onComplate: (Ayah complatedAyah, bool partEnded) => _onComplateMultiAudio(
        quranCubit: quranCubit,
        quranAudioBtn: quranAudioBtn,
        complatedAyah: complatedAyah,
        partEnded: partEnded,
      ),
    );
    onDone?.call();
  }

  void _onComplateSingleAudio({
    required HomeQuranAudioButtonCubit audioBtnCubit,
    required HomeQuranCardCubit homeQuranCardCubit,
    required QuranCardModel quranCardModel,
  }) {
    audioBtnCubit.pause();
    homeQuranCardCubit.setNextAyah(
      quranCardModel.surahNumber,
      quranCardModel.ayahNumber,
    );
  }

  void _onComplateMultiAudio({
    required QuranAudioButtonCubit quranAudioBtn,
    required QuranCubit quranCubit,
    required Ayah complatedAyah,
    required bool partEnded,
  }) {
    //check if part ended
    if (partEnded) {
      //check to repeat same part
      // if (quranCubit.state.resitationSettings.isUnlimitRepeatAll) {
      //   quranCubit.updateSelectedAyah(complatedAyah);
      //   return;
      // } else if (quranCubit.state.resitationSettings.repeetAllCount > quranAudioBtn.currentAllPartRepeatCount) {
      //   quranAudioBtn.currentAllPartRepeatCount++;
      //   quranCubit.updateSelectedAyah(complatedAyah);
      //   quranCubit.updateResitationSettingsDecreaseRepeatAllCount();
      //   return;
      // }

      //end part count
      quranCubit.hideSelectedAyah();
      return;
    }

    //check to repeat same ayah
    // if (quranCubit.state.resitationSettings.isUnlimitRepeatAyah) {
    //   quranCubit.updateSelectedAyah(complatedAyah);
    //   return;
    // } else if (quranCubit.state.resitationSettings.repeetAyahCount > quranAudioBtn.currentAyahRepeatCount) {
    //   quranAudioBtn.currentAyahRepeatCount++;
    //   quranCubit.updateSelectedAyah(complatedAyah);
    //   quranCubit.updateResitationSettingsDecreaseRepeatAyahCount();
    //   return;
    // }
    // quranAudioBtn.currentAyahRepeatCount = 0;

    //update next selected ayah
    var nextAyah = quranCubit.getAyah(
      complatedAyah.surahNumber,
      (complatedAyah.number + 1),
    );
    quranAudioBtn.updateActiveAyah(nextAyah);
    quranCubit.updateSelectedAyah(nextAyah);

    bool isPlaying = quranCubit.isAudioPlaying;
    if (!isPlaying) return;
  }
}
