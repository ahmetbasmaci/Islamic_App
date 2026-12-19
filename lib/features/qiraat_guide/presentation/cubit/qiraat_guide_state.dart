part of 'qiraat_guide_cubit.dart';

class QiraatGuideState extends Equatable {
  final List<QariPair> qariPairs;
  final String selectedQariId;
  final List<QiraatPrincipleRule> principles;
  final List<SurahDiffGroup> surahsWithDiffs;
  final int? selectedSurahNumber;
  final List<WordDiffEntry> wordDiffs;
  final String searchQuery;
  final bool isLoading;

  const QiraatGuideState({
    required this.qariPairs,
    required this.selectedQariId,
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
        principles: [],
        surahsWithDiffs: [],
        selectedSurahNumber: 2, // Start on Al-Baqarah by default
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
      return w.hafsWord.contains(q) ||
          w.shubahWord.contains(q) ||
          w.surahNameAr.contains(q) ||
          w.pronunciationNote.contains(q) ||
          w.ayahNumber.toString() == q;
    }).toList();
  }

  QiraatGuideState copyWith({
    List<QariPair>? qariPairs,
    String? selectedQariId,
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
        principles,
        surahsWithDiffs,
        selectedSurahNumber,
        wordDiffs,
        searchQuery,
        isLoading,
      ];
}
