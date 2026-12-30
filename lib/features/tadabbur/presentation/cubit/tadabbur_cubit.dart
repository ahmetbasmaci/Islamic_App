import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/tadabbur_local_data_source.dart';
import '../../domain/entities/tadabbur_note.dart';

part 'tadabbur_state.dart';

class TadabburCubit extends Cubit<TadabburState> {
  final ITadabburLocalDataSource _dataSource;

  TadabburCubit({required ITadabburLocalDataSource dataSource})
      : _dataSource = dataSource,
        super(TadabburState.initial());

  Future<void> loadNotes() async {
    emit(state.copyWith(isLoading: true));
    try {
      final notes = await _dataSource.getAllNotes();
      if (!isClosed) {
        emit(state.copyWith(notes: notes, isLoading: false));
      }
    } catch (e) {
      if (!isClosed) {
        emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      }
    }
  }

  Future<TadabburNote> saveNote({
    TadabburNote? existing,
    required int surahNumber,
    required int ayahNumber,
    required int pageNumber,
    required String surahName,
    required String ayahText,
    required String noteText,
    required TadabburTag tag,
    DateTime? now,
  }) async {
    final ts = now ?? DateTime.now();
    final trimmed = noteText.trim();
    if (existing != null && existing.id != null) {
      final updated = existing.copyWith(
        noteText: trimmed,
        tag: tag,
        updatedAt: ts,
      );
      await _dataSource.updateNote(updated);
      final next = state.notes
          .map((n) => n.id == updated.id ? updated : n)
          .toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      if (!isClosed) emit(state.copyWith(notes: next));
      return updated;
    }

    final draft = TadabburNote(
      surahNumber: surahNumber,
      ayahNumber: ayahNumber,
      pageNumber: pageNumber,
      surahName: surahName,
      ayahText: ayahText,
      noteText: trimmed,
      tag: tag,
      createdAt: ts,
      updatedAt: ts,
    );
    final newId = await _dataSource.insertNote(draft);
    final saved = draft.copyWith(id: newId);
    final next = [saved, ...state.notes]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (!isClosed) emit(state.copyWith(notes: next));
    return saved;
  }

  Future<void> deleteNote(int id) async {
    await _dataSource.deleteNote(id);
    final next = state.notes.where((n) => n.id != id).toList();
    if (!isClosed) emit(state.copyWith(notes: next));
  }

  Future<void> restoreNote(TadabburNote note) async {
    final insertedId = await _dataSource.insertNote(note, preserveId: note.id != null);
    final restored = note.copyWith(id: note.id ?? insertedId);
    final next = [restored, ...state.notes.where((n) => n.id != restored.id)]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (!isClosed) emit(state.copyWith(notes: next));
  }

  void setFilterTag(TadabburTag? tag) {
    if (tag == null) {
      emit(state.copyWith(clearFilterTag: true));
    } else {
      emit(state.copyWith(filterTag: tag));
    }
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }
}
