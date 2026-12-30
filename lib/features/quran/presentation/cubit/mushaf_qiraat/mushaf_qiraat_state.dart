part of 'mushaf_qiraat_cubit.dart';

enum MemorizationMaskMode {
  off,
  hideAllWords,
  showFirstWordOnly,
  hideAyahEndings;

  String localizedLabel(AppStrings s) {
    switch (this) {
      case MemorizationMaskMode.off:
        return s.quranHifzModeOff;
      case MemorizationMaskMode.hideAllWords:
        return s.quranHifzModeHideAllWords;
      case MemorizationMaskMode.showFirstWordOnly:
        return s.quranHifzModeFirstWord;
      case MemorizationMaskMode.hideAyahEndings:
        return s.quranHifzModeHideEndings;
    }
  }

  String localizedDescription(AppStrings s) {
    switch (this) {
      case MemorizationMaskMode.off:
        return s.quranHifzModeOffDesc;
      case MemorizationMaskMode.hideAllWords:
        return s.quranHifzModeHideAllDesc;
      case MemorizationMaskMode.showFirstWordOnly:
        return s.quranHifzModeFirstWordDesc;
      case MemorizationMaskMode.hideAyahEndings:
        return s.quranHifzModeHideEndingsDesc;
    }
  }
}

class MushafQiraatState extends Equatable {
  final QiraahRiwayah activeRiwayah;
  final QiraahRiwayah compareRiwayah;
  final bool showDiffsWithCounterpart;
  final bool showTajweedColors;
  final MushafPaperTheme paperTheme;
  final bool largeTextMode;
  final Map<int, MushafPageLayout> loadedPages;
  final MemorizationMaskMode memorizationMode;
  final Set<String> revealedMemorizationKeys;
  final String? errorMessage;

  const MushafQiraatState({
    required this.activeRiwayah,
    this.compareRiwayah = QiraahRiwayah.shubahAsim,
    required this.showDiffsWithCounterpart,
    this.showTajweedColors = false,
    this.paperTheme = MushafPaperTheme.parchment,
    this.largeTextMode = false,
    required this.loadedPages,
    this.memorizationMode = MemorizationMaskMode.off,
    this.revealedMemorizationKeys = const <String>{},
    this.errorMessage,
  });

  factory MushafQiraatState.initial() => const MushafQiraatState(
        activeRiwayah: QiraahRiwayah.hafsAsim,
        compareRiwayah: QiraahRiwayah.shubahAsim,
        showDiffsWithCounterpart: true,
        showTajweedColors: false,
        paperTheme: MushafPaperTheme.parchment,
        loadedPages: {},
      );

  bool get isMemorizationActive => memorizationMode != MemorizationMaskMode.off;

  RiwayahProfile get activeProfile => RiwayahCatalog.byType(activeRiwayah);
  RiwayahProfile get counterpartProfile => RiwayahCatalog.byType(compareRiwayah);
  bool get isSameImamComparison =>
      RiwayahCatalog.isSameImamPair(activeRiwayah, compareRiwayah);

  String memorizationKeyForWord(MushafWord word) {
    return '${word.surahNumber}:${word.ayahNumber}';
  }

  bool isWordMasked(
    MushafWord word, {
    ({int minIdx, int maxIdx})? ayahBounds,
  }) {
    if (memorizationMode == MemorizationMaskMode.off || word.isAyahEnd) {
      return false;
    }
    final key = memorizationKeyForWord(word);
    if (revealedMemorizationKeys.contains(key)) {
      return false;
    }
    switch (memorizationMode) {
      case MemorizationMaskMode.off:
        return false;
      case MemorizationMaskMode.hideAllWords:
        return true;
      case MemorizationMaskMode.showFirstWordOnly:
        final firstIdx = ayahBounds?.minIdx ?? 1;
        return word.wordIndexInAyah > firstIdx;
      case MemorizationMaskMode.hideAyahEndings:
        if (ayahBounds == null) return false;
        final count = ayahBounds.maxIdx - ayahBounds.minIdx + 1;
        final hideCount = count <= 2 ? 1 : (count <= 5 ? 2 : 3);
        return word.wordIndexInAyah > ayahBounds.maxIdx - hideCount;
    }
  }

  MushafQiraatState copyWith({
    QiraahRiwayah? activeRiwayah,
    QiraahRiwayah? compareRiwayah,
    bool? showDiffsWithCounterpart,
    bool? showTajweedColors,
    MushafPaperTheme? paperTheme,
    bool? largeTextMode,
    Map<int, MushafPageLayout>? loadedPages,
    MemorizationMaskMode? memorizationMode,
    Set<String>? revealedMemorizationKeys,
    String? errorMessage,
  }) {
    return MushafQiraatState(
      activeRiwayah: activeRiwayah ?? this.activeRiwayah,
      compareRiwayah: compareRiwayah ?? this.compareRiwayah,
      showDiffsWithCounterpart: showDiffsWithCounterpart ?? this.showDiffsWithCounterpart,
      showTajweedColors: showTajweedColors ?? this.showTajweedColors,
      paperTheme: paperTheme ?? this.paperTheme,
      largeTextMode: largeTextMode ?? this.largeTextMode,
      loadedPages: loadedPages ?? this.loadedPages,
      memorizationMode: memorizationMode ?? this.memorizationMode,
      revealedMemorizationKeys: revealedMemorizationKeys ?? this.revealedMemorizationKeys,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        activeRiwayah,
        compareRiwayah,
        showDiffsWithCounterpart,
        showTajweedColors,
        paperTheme,
        largeTextMode,
        loadedPages,
        memorizationMode,
        revealedMemorizationKeys,
        errorMessage,
      ];
}
