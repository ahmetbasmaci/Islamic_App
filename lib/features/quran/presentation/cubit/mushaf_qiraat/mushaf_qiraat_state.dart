part of 'mushaf_qiraat_cubit.dart';

enum MemorizationMaskMode {
  off,
  hideAllWords,
}

class MushafQiraatState extends Equatable {
  final QiraahRiwayah activeRiwayah;
  final QiraahRiwayah compareRiwayah;
  final bool showDiffsWithCounterpart;
  final MushafPaperTheme paperTheme;
  final Map<int, MushafPageLayout> loadedPages;
  final MemorizationMaskMode memorizationMode;
  final Set<String> revealedMemorizationKeys;
  final String? errorMessage;

  const MushafQiraatState({
    required this.activeRiwayah,
    this.compareRiwayah = QiraahRiwayah.shubahAsim,
    required this.showDiffsWithCounterpart,
    this.paperTheme = MushafPaperTheme.parchment,
    required this.loadedPages,
    this.memorizationMode = MemorizationMaskMode.off,
    this.revealedMemorizationKeys = const <String>{},
    this.errorMessage,
  });

  factory MushafQiraatState.initial() => const MushafQiraatState(
        activeRiwayah: QiraahRiwayah.hafsAsim,
        compareRiwayah: QiraahRiwayah.shubahAsim,
        showDiffsWithCounterpart: true,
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

  bool isWordMasked(MushafWord word) {
    if (memorizationMode == MemorizationMaskMode.off || word.isAyahEnd) {
      return false;
    }
    final key = memorizationKeyForWord(word);
    if (revealedMemorizationKeys.contains(key)) {
      return false;
    }
    return memorizationMode == MemorizationMaskMode.hideAllWords;
  }

  MushafQiraatState copyWith({
    QiraahRiwayah? activeRiwayah,
    QiraahRiwayah? compareRiwayah,
    bool? showDiffsWithCounterpart,
    MushafPaperTheme? paperTheme,
    Map<int, MushafPageLayout>? loadedPages,
    MemorizationMaskMode? memorizationMode,
    Set<String>? revealedMemorizationKeys,
    String? errorMessage,
  }) {
    return MushafQiraatState(
      activeRiwayah: activeRiwayah ?? this.activeRiwayah,
      compareRiwayah: compareRiwayah ?? this.compareRiwayah,
      showDiffsWithCounterpart: showDiffsWithCounterpart ?? this.showDiffsWithCounterpart,
      paperTheme: paperTheme ?? this.paperTheme,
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
        paperTheme,
        loadedPages,
        memorizationMode,
        revealedMemorizationKeys,
        errorMessage,
      ];
}
