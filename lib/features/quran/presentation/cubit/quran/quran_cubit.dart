import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/helpers/dialogs_helper.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/services/app_review_service.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/resources/app_constants.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/src/injection_container.dart';

import '../../../../tafseer/tafseer.dart';
part 'quran_state.dart';

class QuranCubit extends Cubit<QuranState> {
  final IQuranDataRepository quranDataRepository;
  final ITafseerRepository tafseerManagerRepository;
  QuranCubit({
    required this.quranDataRepository,
    required this.tafseerManagerRepository,
  }) : super(QuranState.initial());

  static const int defaultTotalPages = 604;
  static const int kahfStartPageIndex = 292; // Page 293 (0-based index)

  PageController? _pageController;
  Timer? _savePageDebounce;
  Timer? _khatmahDwellTimer;
  int _currentPageIndex = 0;
  final Set<int> _sessionReadPages = <int>{};
  bool _readingMilestoneRecorded = false;

  int get totalPages => defaultTotalPages;
  PageController get pageController => _pageController ??= PageController(initialPage: _currentPageIndex);

  void initPage(TickerProvider quranTicker, bool showInKahf) {
    final initialIndex = _resolveInitialPageIndex(showInKahf);
    _currentPageIndex = initialIndex;
    _pageController?.dispose();
    _pageController = PageController(initialPage: initialIndex);

    _hideTopFooterPartsVisabilety();

    final double quranFontSize = _getSavedQuranFontSize;
    final bool showTafseerPage = _getSavedQuranTafsserMode;
    final List<MarkedPage> markedPages = _getSavedSavedMarkedPages;
    final List<Ayah> markedAyah = _getSavedSavedMarkedAyahs;

    emit(state.copyWith(
      quranFontSize: quranFontSize,
      showTafseerPage: showTafseerPage,
      markedPages: markedPages,
      markedAyahs: markedAyah,
    ));

    _updateCurrentPageInfo(initialIndex);

    // If allQuran.json is still parsing in background isolate on cold start,
    // refresh page metadata seamlessly once it finishes.
    if (isEmpty) {
      GetItManager.instance.ensureQuranDataLoaded().then((_) {
        if (!isClosed) _updateCurrentPageInfo(_currentPageIndex);
      });
    }
  }

  void disposePage() {
    _savePageDebounce?.cancel();
    _savePageDebounce = null;
    _khatmahDwellTimer?.cancel();
    _khatmahDwellTimer = null;
    _pageController?.dispose();
    _pageController = null;
  }

  void _scheduleKhatmahAutoTrack(int pageNumber) {
    _khatmahDwellTimer?.cancel();
    _khatmahDwellTimer = Timer(const Duration(seconds: 12), () async {
      if (isClosed) return;
      try {
        final advanced = await GetItManager.instance.khatmahCubit
            .autoTrackPageVisited(pageNumber);
        if (advanced && !isClosed) {
          final isAr = AppConstants.navigatorKey.currentContext?.isArabicLang ?? true;
          final pageStr = isAr ? pageNumber.arabicNumber : '$pageNumber';
          ToatsHelper.show(AppStrings.current.khatmahAutoTrackedToast(pageStr));
        }
      } catch (_) {}
    });
  }

  void onPageChanged(int index) {
    _currentPageIndex = index;
    _updateCurrentPageInfo(index);
    _scheduleKhatmahAutoTrack(index + 1);
    if (!_readingMilestoneRecorded) {
      _sessionReadPages.add(index);
      if (_sessionReadPages.length >= 5) {
        _readingMilestoneRecorded = true;
        unawaited(
          GetItManager.instance.appReviewService
              .recordMilestone(ReviewMilestone.mushafReadingSession),
        );
      }
    }
  }

  void goToPage(int page) {
    final safeIndex = page.clamp(0, totalPages - 1);
    _currentPageIndex = safeIndex;
    if (_pageController != null && _pageController!.hasClients) {
      _pageController!.jumpToPage(safeIndex);
    }
    _updateCurrentPageInfo(safeIndex);
  }

  void updateCurrentPageInfoBySurahName(String surahName) {
    Surah surah = getSurahByName(surahName);
    updateCurrentPageInfoBySurah(surah);
  }

  void updateCurrentPageInfoBySurahNumber(int surahNumber) {
    Surah surah = getSurahByNumber(surahNumber);
    updateCurrentPageInfoBySurah(surah);
  }

  void updateCurrentPageInfoBySurah(Surah surah) {
    SelectedPageInfo newSelectedPage = SelectedPageInfo(
      juz: surah.ayahs.first.juz,
      pageNumber: surah.ayahs.first.page,
      surahNumber: surah.number,
      surahName: surah.name,
    );
    emit(state.copyWith(selectedPageInfo: newSelectedPage));
    goToPage(surah.ayahs.first.page - 1);

    _updateSelectStartEndAyahs();
    _hideTopFooterPartsVisabilety();
  }

  void updateSelectedAyah(Ayah ayah) {
    emit(state.copyWith(selectedAyah: ayah));
    if (isAudioPlaying) {
      if (state.selectedPageInfo.pageNumber != ayah.page || state.selectedPageInfo.surahName != ayah.surahName) {
        goToPage(ayah.page - 1);
      }
    }
  }

  void updateSelectedAyahByNumber(int ayahNumber) {
    Ayah ayah = Ayah.empty();

    //first ayah in fatiha (basmalah)
    if (state.selectedPageInfo.surahNumber == 1) {
      ayah = getAyah(state.selectedPageInfo.surahNumber, ayahNumber + 1);
    } else {
      ayah = getAyah(state.selectedPageInfo.surahNumber, ayahNumber);
    }
    updateSelectedAyah(ayah);
  }

  void updateQuranFontSize(double fontSize) async {
    await quranDataRepository.saveQuranFontSize(fontSize);
    emit(state.copyWith(quranFontSize: fontSize));
  }

  void showAddQuranPageMarkDialog() async {
    final markedList = List<MarkedPage>.from(state.markedPages);

    MarkedPage pageProp = markedList.firstWhere(
      (element) => element.pageNumber == state.selectedPageInfo.pageNumber,
      orElse: () => MarkedPage(
        pageNumber: state.selectedPageInfo.pageNumber,
        juz: state.selectedPageInfo.juz,
        surahName: state.selectedPageInfo.surahName,
        isMarked: false,
      ),
    );
    final action = await DialogsHelper.showAddQuranPageMarkDialog(pageProp);
    if (action == null) return;

    if (action.remove) {
      markedList.removeWhere((element) => element.pageNumber == pageProp.pageNumber);
      ToatsHelper.show(AppStrings.current.quranBookmarkRemoved);
    } else {
      final chosenCategory = action.category ?? BookmarkCategory.general;
      markedList.removeWhere((element) => element.pageNumber == pageProp.pageNumber);
      markedList.add(MarkedPage(
        pageNumber: pageProp.pageNumber,
        juz: pageProp.juz,
        surahName: pageProp.surahName,
        isMarked: true,
        category: chosenCategory,
      ));
      ToatsHelper.show(AppStrings.current.quranBookmarkAdded);
    }
    var savingResult = await quranDataRepository.savedMarkedPages(markedList);

    savingResult.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => emit(state.copyWith(markedPages: markedList)),
    );
    _hideTopFooterPartsVisabilety();
  }

  void addBookMarkToAyah(Ayah ayah) async {
    final markedList = List<Ayah>.from(state.markedAyahs);

    if (markedList.contains(ayah)) {
      markedList.remove(ayah);
      ToatsHelper.show(AppStrings.current.quranBookmarkRemoved);
    } else {
      markedList.add(ayah.copyWith(isMarked: true));
      ToatsHelper.show(AppStrings.current.quranBookmarkAdded);
    }
    var savingResult = await quranDataRepository.savedMarkedAyahs(markedList);

    savingResult.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => emit(state.copyWith(markedAyahs: markedList)),
    );
    _hideTopFooterPartsVisabilety();
  }

  void updateResitationSettingsStartAyah(Ayah newStartAyah) {
    emit(
      state.copyWith(
        resitationSettings: state.resitationSettings.copyWith(
          startAyah: newStartAyah,
          endAyah: newStartAyah.number > state.resitationSettings.endAyah.number
              ? getSurahByNumber(newStartAyah.surahNumber).ayahs.last
              : null,
        ),
      ),
    );
  }

  void updateResitationSettingsEndAyah(Ayah ayah) {
    emit(state.copyWith(
      resitationSettings: state.resitationSettings.copyWith(endAyah: ayah),
    ));
  }

  void updateResitationSettingsUnlimitedRepeatAyah(bool newValue) {
    emit(state.copyWith(
      resitationSettings: state.resitationSettings.copyWith(isUnlimitRepeatAyah: newValue),
    ));
  }

  void updateResitationSettingsUnlimitedRepeatAll(bool newValue) {
    emit(state.copyWith(
      resitationSettings: state.resitationSettings.copyWith(isUnlimitRepeatAll: newValue),
    ));
  }

  void updateResitationSettingsInecreaseRepeatAllCount() {
    emit(state.copyWith(
      resitationSettings:
          state.resitationSettings.copyWith(repeetAllCount: state.resitationSettings.repeetAllCount + 1),
    ));
  }

  void updateResitationSettingsInecreaseRepeatAyahCount() {
    emit(state.copyWith(
      resitationSettings:
          state.resitationSettings.copyWith(repeetAyahCount: state.resitationSettings.repeetAyahCount + 1),
    ));
  }

  void updateResitationSettingsDecreaseRepeatAllCount() {
    if (state.resitationSettings.repeetAllCount == 1) return;
    emit(state.copyWith(
      resitationSettings:
          state.resitationSettings.copyWith(repeetAllCount: state.resitationSettings.repeetAllCount - 1),
    ));
  }

  void updateResitationSettingsDecreaseRepeatAyahCount() {
    if (state.resitationSettings.repeetAyahCount == 1) return;
    emit(state.copyWith(
      resitationSettings:
          state.resitationSettings.copyWith(repeetAyahCount: state.resitationSettings.repeetAyahCount - 1),
    ));
  }

  void endDrawerSavedItemPressed(int page) {
    openBookmarkedPage(page);
  }

  void openBookmarkedPage(int pageNumber) {
    if (pageNumber <= 0) return;
    goToPage(pageNumber - 1);
    hideSelectedAyah();
    _hideTopFooterPartsVisabilety();
    AppConstants.scaffoldKey.currentState?.closeDrawer();
  }

  void openBookmarkedAyah(Ayah ayah) {
    if (ayah.page <= 0) return;
    goToPage(ayah.page - 1);
    updateSelectedAyah(ayah);
    _hideTopFooterPartsVisabilety();
    AppConstants.scaffoldKey.currentState?.closeDrawer();
  }

  void removeMarkedPage(int pageNumber) async {
    final markedList = List<MarkedPage>.from(state.markedPages)
      ..removeWhere((element) => element.pageNumber == pageNumber);
    await quranDataRepository.savedMarkedPages(markedList);
    emit(state.copyWith(markedPages: markedList));
    ToatsHelper.show(AppStrings.current.quranPageRemovedFromBookmarks);
  }

  void removeMarkedAyah(Ayah ayah) async {
    final markedList = List<Ayah>.from(state.markedAyahs)
      ..removeWhere(
        (element) =>
            element.surahNumber == ayah.surahNumber &&
            element.number == ayah.number,
      );
    await quranDataRepository.savedMarkedAyahs(markedList);
    emit(state.copyWith(markedAyahs: markedList));
    ToatsHelper.show(AppStrings.current.quranAyahRemovedFromBookmarks);
  }

  int _resolveInitialPageIndex(bool showInKahf) {
    if (showInKahf) return kahfStartPageIndex;
    int savedIndex = 0;
    final result = quranDataRepository.getSavedCurrentPageIndex;
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (pageIndex) => savedIndex = pageIndex,
    );
    return savedIndex.clamp(0, totalPages - 1);
  }

  void _updateCurrentPageInfo([int? pageIndex]) {
    final targetIndex = (pageIndex ?? _currentPageIndex).clamp(0, totalPages - 1);
    _savePageDebounce?.cancel();
    _savePageDebounce = Timer(const Duration(milliseconds: 300), () {
      quranDataRepository.saveCurrentPageIndex(targetIndex);
    });

    final result = quranDataRepository.getAyahsInPage(targetIndex + 1);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (ayahsInPage) {
        if (ayahsInPage.isEmpty) return;
        final int pageNumber = targetIndex + 1;
        if (pageNumber == state.selectedPageInfo.pageNumber &&
            ayahsInPage.first.surahNumber == state.selectedPageInfo.surahNumber) {
          return;
        }

        final Ayah ayah = ayahsInPage.first;
        final SelectedPageInfo newSelectedPage = state.selectedPageInfo.copyWith(
          juz: ayah.juz,
          pageNumber: pageNumber,
          surahNumber: ayah.surahNumber,
          surahName: ayah.surahName,
        );

        ResitationSettings? updatedResitation;
        if (ayah.surahNumber != state.resitationSettings.startAyah.surahNumber) {
          final List<Ayah> surahAyahs = getSurahByNumber(ayah.surahNumber).ayahs;
          if (surahAyahs.isNotEmpty) {
            final firstPlayableAyah = surahAyahs.firstWhere(
              (a) => !a.isBasmalah || a.surahNumber == 1,
              orElse: () => surahAyahs.first,
            );
            updatedResitation = state.resitationSettings.copyWith(
              startAyah: firstPlayableAyah,
              endAyah: surahAyahs.last,
            );
          }
        }

        emit(state.copyWith(
          selectedPageInfo: newSelectedPage,
          resitationSettings: updatedResitation,
        ));
      },
    );
  }

  void _updateSelectStartEndAyahs() {
    if (state.selectedPageInfo.surahNumber != state.resitationSettings.startAyah.surahNumber) {
      final List<Ayah> ayahs = getSurahByNumber(state.selectedPageInfo.surahNumber).ayahs;
      if (ayahs.isEmpty) return;

      final firstPlayableAyah = ayahs.firstWhere(
        (a) => !a.isBasmalah || a.surahNumber == 1,
        orElse: () => ayahs.first,
      );

      emit(
        state.copyWith(
          resitationSettings: state.resitationSettings.copyWith(
            startAyah: firstPlayableAyah,
            endAyah: ayahs.last,
          ),
        ),
      );
    }
  }

  void hideTopFooterPart() => _hideTopFooterPartsVisabilety();

  void toggleTopFooterPart() => _triggerTopFooterPartsVisabilety();

  void _hideTopFooterPartsVisabilety() {
    if (!state.showTopFooterPart) return;
    emit(state.copyWith(showTopFooterPart: false));
  }

  void _showTopFooterPartsVisabilety() {
    if (state.showTopFooterPart) return;
    emit(state.copyWith(showTopFooterPart: true));
  }

  void _triggerTopFooterPartsVisabilety() {
    if (state.showTopFooterPart)
      _hideTopFooterPartsVisabilety();
    else
      _showTopFooterPartsVisabilety();
  }

  void hideSelectedAyah() {
    emit(state.copyWith(selectedAyah: Ayah.empty()));
  }

  void pagePressed() {
    _triggerTopFooterPartsVisabilety();

    if (isAudioPlaying) return;

    hideSelectedAyah();
  }

  bool get isAudioPlaying {
    var result = quranDataRepository.isAudioPlaying;
    bool isPlaying = false;
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (value) {
        isPlaying = value;
      },
    );
    return isPlaying;
  }

  void changeShowTafseerPage() async {
    final nextMode = !state.showTafseerPage;
    quranDataRepository.saveQuranTafsserMode(nextMode);
    emit(state.copyWith(showTafseerPage: nextMode));
  }

  double get _getSavedQuranFontSize {
    double quranFontSize = AppSizes.minQuranFontSize;
    var result = quranDataRepository.getSavedQuranFontSize;
    result.fold(
      (l) => null,
      (savedSize) => quranFontSize = savedSize,
    );
    return quranFontSize;
  }

  bool get _getSavedQuranTafsserMode {
    bool showTafseerPage = false;
    var result = quranDataRepository.getSavedQuranTafsserMode;
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (savedTafseerMode) => showTafseerPage = savedTafseerMode,
    );
    return showTafseerPage;
  }

  List<MarkedPage> get _getSavedSavedMarkedPages {
    List<MarkedPage> resutlList = [];
    var resutl = quranDataRepository.getSavedMarkedPages;

    resutl.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (savedMarkedPages) => resutlList = savedMarkedPages,
    );
    return resutlList;
  }

  List<Ayah> get _getSavedSavedMarkedAyahs {
    List<Ayah> resutlList = [];
    var resutl = quranDataRepository.getSavedMarkedAyahs;

    resutl.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (savedMarkedPages) => resutlList = savedMarkedPages,
    );
    return resutlList;
  }

  List<Surah> get allSurahs {
    List<Surah> surahs = [];
    var result = quranDataRepository.allSurahs;
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => surahs = r,
    );
    return surahs;
  }

  Surah getSurahByPage(int page) {
    Surah surah = Surah.empty();
    var result = quranDataRepository.getSurahByPage(page);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => surah = r,
    );
    return surah;
  }

  Surah getSurahByName(String surahName) {
    Surah surah = Surah.empty();
    var result = quranDataRepository.getSurahByName(surahName);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => surah = r,
    );
    return surah;
  }

  Surah getSurahByNumber(int surahNumber) {
    Surah surah = Surah.empty();
    var result = quranDataRepository.getSurahByNumber(surahNumber);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => surah = r,
    );
    return surah;
  }

  List<Surah> getMatchedSurah(String surahName) {
    List<Surah> surahs = [];
    var result = quranDataRepository.getMatchedSurah(surahName);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => surahs = r,
    );
    return surahs;
  }

  List<Ayah> getAyahsDialogList(bool isStartAyah) {
    List<Ayah> ayahs = [];
    int surahNumber = state.resitationSettings.startAyah.surahNumber;
    ayahs.addAll(getSurahByNumber(surahNumber).ayahs);
    ayahs.removeWhere((element) => element.isBasmalah);
    if (!isStartAyah) {
      if (state.resitationSettings.startAyah.number == 0) {
        emit(state.copyWith(
          resitationSettings: state.resitationSettings.copyWith(
            startAyah: state.resitationSettings.startAyah.copyWith(number: 1),
          ),
        ));
      }
      ayahs.removeRange(0, state.resitationSettings.startAyah.number - 1);
    }

    return ayahs;
  }

  List<Ayah> getAyahsInCurrentPage() {
    List<Ayah> allAyahsInPage = [];
    var result = quranDataRepository.getAyahsInPage(state.selectedPageInfo.pageNumber);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => allAyahsInPage = r,
    );
    return allAyahsInPage;
  }

  List<Ayah> getAyahsInPage(int page) {
    List<Ayah> allAyahsInPage = [];
    var result = quranDataRepository.getAyahsInPage(page);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => allAyahsInPage = r,
    );
    return allAyahsInPage;
  }

  Ayah getResitationSettingsAyah({required bool isStartAyah}) {
    if (isStartAyah) {
      return state.resitationSettings.startAyah;
    } else {
      return state.resitationSettings.endAyah;
    }
  }

  Ayah getAyah(int surahNumber, int ayahNumber) {
    Ayah ayah = Ayah.empty();
    var result = quranDataRepository.getAyah(surahNumber, ayahNumber);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => ayah = r,
    );
    return ayah;
  }

  Ayah getRandomAyah() {
    Ayah ayah = Ayah.empty();
    var result = quranDataRepository.getRandomAyah();
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => ayah = r,
    );
    return ayah;
  }

  Ayah getRandomAyahBySureNumber(int sureNumber) {
    Ayah ayah = Ayah.empty();
    var result = quranDataRepository.getRandomAyahBySureNumber(sureNumber);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => ayah = r,
    );
    return ayah;
  }

  bool get isEmpty {
    bool isEmpty = false;
    var result = quranDataRepository.isEmpty;
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => isEmpty = r,
    );
    return isEmpty;
  }

  bool get isNotEmpty {
    bool isNotEmpty = false;
    var result = quranDataRepository.isNotEmpty;
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => isNotEmpty = r,
    );
    return isNotEmpty;
  }

  int get surahsCount {
    int surahsCount = 0;
    var result = quranDataRepository.surahsCount;
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => surahsCount = r,
    );
    return surahsCount;
  }

  int getJuzNumberByPage(int page) {
    int juzNumberByPage = 0;
    var result = quranDataRepository.getJuzNumberByPage(page);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => juzNumberByPage = r,
    );
    return juzNumberByPage;
  }

  int getPageInJuz(int page) {
    int pageInJuz = 0;
    var result = quranDataRepository.getPageInJuz(page);
    result.fold(
      (l) => emit(state.copyWith(message: l.message)),
      (r) => pageInJuz = r,
    );
    return pageInJuz;
  }
}
