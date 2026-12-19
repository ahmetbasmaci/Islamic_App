part of 'mushaf_qiraat_cubit.dart';

enum MemorizationMaskMode {
  off,
  hideAyahs,
  hideAllWords,
  hideAlternateWords,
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

  /// Key used to reveal/hide a tapped word or ayah in memorization mode.
  String memorizationKeyForWord(MushafWord word) {
    if (memorizationMode == MemorizationMaskMode.hideAlternateWords) {
      return '${word.surahNumber}:${word.ayahNumber}:${word.wordIndexInAyah}';
    }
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
    switch (memorizationMode) {
      case MemorizationMaskMode.off:
        return false;
      case MemorizationMaskMode.hideAyahs:
        // Keep the very first word of each ayah visible as a memory cue.
        return word.wordIndexInAyah > 1;
      case MemorizationMaskMode.hideAllWords:
        // Hide every word of the ayah including the first word; only ayah-end markers remain.
        return true;
      case MemorizationMaskMode.hideAlternateWords:
        // Mask every even-positioned word while keeping odd cue words visible.
        return word.wordIndexInAyah.isEven;
    }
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
