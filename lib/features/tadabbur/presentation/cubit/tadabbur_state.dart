part of 'tadabbur_cubit.dart';

class TadabburState extends Equatable {
  final List<TadabburNote> notes;
  final TadabburTag? filterTag;
  final String searchQuery;
  final bool isLoading;
  final String? errorMessage;

  const TadabburState({
    required this.notes,
    this.filterTag,
    this.searchQuery = '',
    this.isLoading = false,
    this.errorMessage,
  });

  factory TadabburState.initial() => const TadabburState(notes: []);

  Set<String> get ayahKeysWithNotes =>
      notes.map((n) => n.ayahKey).toSet();

  List<TadabburNote> notesForAyah(int surahNumber, int ayahNumber) {
    final key = '$surahNumber:$ayahNumber';
    return notes.where((n) => n.ayahKey == key).toList(growable: false);
  }

  List<TadabburNote> get filteredNotes {
    final q = searchQuery.trim().toLowerCase();
    return notes.where((n) {
      if (filterTag != null && n.tag != filterTag) return false;
      if (q.isEmpty) return true;
      return n.noteText.toLowerCase().contains(q) ||
          n.surahName.toLowerCase().contains(q) ||
          n.ayahText.toLowerCase().contains(q);
    }).toList(growable: false);
  }

  TadabburState copyWith({
    List<TadabburNote>? notes,
    TadabburTag? filterTag,
    bool clearFilterTag = false,
    String? searchQuery,
    bool? isLoading,
    String? errorMessage,
  }) {
    return TadabburState(
      notes: notes ?? this.notes,
      filterTag: clearFilterTag ? null : (filterTag ?? this.filterTag),
      searchQuery: searchQuery ?? this.searchQuery,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [notes, filterTag, searchQuery, isLoading, errorMessage];
}
