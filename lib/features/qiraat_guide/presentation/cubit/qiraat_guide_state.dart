part of 'qiraat_guide_cubit.dart';

class QiraatGuideState extends Equatable {
  final List<QariPair> qariPairs;
  final String selectedQariId;
  final QiraahRiwayah primaryRiwayah;
  final QiraahRiwayah secondaryRiwayah;
  final List<QiraatPrincipleRule> principles;
  final List<SurahDiffGroup> surahsWithDiffs;
  final int? selectedSurahNumber;
  final List<WordDiffEntry> wordDiffs;
  final String searchQuery;
  final bool isLoading;

  const QiraatGuideState({
    required this.qariPairs,
    required this.selectedQariId,
    this.primaryRiwayah = QiraahRiwayah.hafsAsim,
    this.secondaryRiwayah = QiraahRiwayah.shubahAsim,
    required this.principles,
    required this.surahsWithDiffs,
    this.selectedSurahNumber,
    required this.wordDiffs,
    required this.searchQuery,
    required this.isLoading,
  });

  factory QiraatGuideState.initial() => const QiraatGuideState(
        qariPairs: [],
        selectedQariId: 'asim',
        primaryRiwayah: QiraahRiwayah.hafsAsim,
        secondaryRiwayah: QiraahRiwayah.shubahAsim,
        principles: [],
        surahsWithDiffs: [],
        selectedSurahNumber: 2,
        wordDiffs: [],
        searchQuery: '',
        isLoading: true,
      );

  QariPair? get activeQari {
    final matches = qariPairs.where((q) => q.id == selectedQariId);
    return matches.isNotEmpty ? matches.first : null;
  }

  List<WordDiffEntry> get filteredWordDiffs {
    if (searchQuery.trim().isEmpty) return wordDiffs;
    final q = searchQuery.trim();
    return wordDiffs.where((w) {
      return w.primaryWord.contains(q) ||
          w.secondaryWord.contains(q) ||
          w.surahNameAr.contains(q) ||
          w.pronunciationNote.contains(q) ||
          w.ayahNumber.toString() == q;
    }).toList();
  }

  QiraatGuideState copyWith({
    List<QariPair>? qariPairs,
    String? selectedQariId,
    QiraahRiwayah? primaryRiwayah,
    QiraahRiwayah? secondaryRiwayah,
    List<QiraatPrincipleRule>? principles,
    List<SurahDiffGroup>? surahsWithDiffs,
    int? selectedSurahNumber,
    bool clearSurahSelection = false,
    List<WordDiffEntry>? wordDiffs,
    String? searchQuery,
    bool? isLoading,
  }) {
    return QiraatGuideState(
      qariPairs: qariPairs ?? this.qariPairs,
      selectedQariId: selectedQariId ?? this.selectedQariId,
      primaryRiwayah: primaryRiwayah ?? this.primaryRiwayah,
      secondaryRiwayah: secondaryRiwayah ?? this.secondaryRiwayah,
      principles: principles ?? this.principles,
      surahsWithDiffs: surahsWithDiffs ?? this.surahsWithDiffs,
      selectedSurahNumber: clearSurahSelection
          ? null
          : (selectedSurahNumber ?? this.selectedSurahNumber),
      wordDiffs: wordDiffs ?? this.wordDiffs,
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [
        qariPairs,
        selectedQariId,
        primaryRiwayah,
        secondaryRiwayah,
        principles,
        surahsWithDiffs,
        selectedSurahNumber,
        wordDiffs,
        searchQuery,
        isLoading,
      ];
}
