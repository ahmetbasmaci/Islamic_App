part of 'mushaf_qiraat_cubit.dart';

enum MemorizationMaskMode {
  off,
  hideAllWords,
}

class MushafQiraatState extends Equatable {
  final QiraahRiwayah activeRiwayah;
  final bool showDiffsWithCounterpart;
  final Map<int, MushafPageLayout> loadedPages;
  final MemorizationMaskMode memorizationMode;
  final Set<String> revealedMemorizationKeys;
  final String? errorMessage;

  const MushafQiraatState({
    required this.activeRiwayah,
    required this.showDiffsWithCounterpart,
    required this.loadedPages,
    this.memorizationMode = MemorizationMaskMode.off,
    this.revealedMemorizationKeys = const <String>{},
    this.errorMessage,
  });

  factory MushafQiraatState.initial() => const MushafQiraatState(
        activeRiwayah: QiraahRiwayah.hafsAsim,
        showDiffsWithCounterpart: true,
        loadedPages: {},
      );

  bool get isMemorizationActive => memorizationMode != MemorizationMaskMode.off;

  RiwayahProfile get activeProfile => RiwayahCatalog.byType(activeRiwayah);
  RiwayahProfile get counterpartProfile => RiwayahCatalog.byType(activeProfile.counterpart);

  /// Key used to reveal/hide a tapped ayah in memorization mode.
  String memorizationKeyForWord(MushafWord word) {
    return '${word.surahNumber}:${word.ayahNumber}';
  }

  /// Returns true if [word] should currently be visually masked on the Mushaf page.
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
    bool? showDiffsWithCounterpart,
    Map<int, MushafPageLayout>? loadedPages,
    MemorizationMaskMode? memorizationMode,
    Set<String>? revealedMemorizationKeys,
    String? errorMessage,
  }) {
    return MushafQiraatState(
      activeRiwayah: activeRiwayah ?? this.activeRiwayah,
      showDiffsWithCounterpart: showDiffsWithCounterpart ?? this.showDiffsWithCounterpart,
      loadedPages: loadedPages ?? this.loadedPages,
      memorizationMode: memorizationMode ?? this.memorizationMode,
      revealedMemorizationKeys: revealedMemorizationKeys ?? this.revealedMemorizationKeys,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        activeRiwayah,
        showDiffsWithCounterpart,
        loadedPages,
        memorizationMode,
        revealedMemorizationKeys,
        errorMessage,
      ];
}
