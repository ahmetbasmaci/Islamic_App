import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/datasources/mushaf_qiraat_data_source.dart';
import '../../../domain/entities/mushaf_page_layout.dart';
import '../../../domain/entities/qiraah_riwayah.dart';

part 'mushaf_qiraat_state.dart';

class MushafQiraatCubit extends Cubit<MushafQiraatState> {
  final IMushafQiraatDataSource _dataSource;
  final Set<int> _inFlightPages = {};

  MushafQiraatCubit({required IMushafQiraatDataSource dataSource})
      : _dataSource = dataSource,
        super(MushafQiraatState.initial());

  void loadSavedPreferences() {
    final riwayah = _dataSource.getSavedRiwayah();
    final showDiffs = _dataSource.getSavedShowQiraatDiffs();
    emit(state.copyWith(
      activeRiwayah: riwayah,
      showDiffsWithCounterpart: showDiffs,
    ));
  }

  /// Synchronous cache lookup so swiped pages render on frame 0 with zero loading flash.
  MushafPageLayout? getCachedPageSync(int pageNumber) {
    return state.loadedPages[pageNumber] ?? _dataSource.getCachedPageLayout(pageNumber);
  }

  Future<void> ensurePageLoaded(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > 604) return;
    if (state.loadedPages.containsKey(pageNumber)) {
      unawaited(_prefetchIntoState(pageNumber));
      return;
    }
    if (_inFlightPages.contains(pageNumber)) return;
    _inFlightPages.add(pageNumber);

    try {
      final layout = await _dataSource.getPageLayout(pageNumber);
      _mergePagesIntoState({pageNumber: layout}, pageNumber);
      unawaited(_prefetchIntoState(pageNumber));
    } catch (e) {
      if (!isClosed) emit(state.copyWith(errorMessage: e.toString()));
    } finally {
      _inFlightPages.remove(pageNumber);
    }
  }

  Future<void> _prefetchIntoState(int pageNumber) async {
    final missingNeighbors = [
      pageNumber + 1,
      pageNumber - 1,
      pageNumber + 2,
      pageNumber - 2,
    ].where((p) => p >= 1 && p <= 604 && !state.loadedPages.containsKey(p)).toList();

    if (missingNeighbors.isEmpty) return;

    final prefetched = await _dataSource.prefetchAdjacent(pageNumber);
    final newEntries = <int, MushafPageLayout>{};
    for (final entry in prefetched.entries) {
      if (!state.loadedPages.containsKey(entry.key)) {
        newEntries[entry.key] = entry.value;
      }
    }
    if (newEntries.isNotEmpty && !isClosed) {
      _mergePagesIntoState(newEntries, pageNumber);
    }
  }

  void _mergePagesIntoState(Map<int, MushafPageLayout> newPages, int anchorPage) {
    final updated = Map<int, MushafPageLayout>.from(state.loadedPages)
      ..addAll(newPages);
    if (updated.length > 24) {
      final keysToDrop = updated.keys
          .where((k) => (k - anchorPage).abs() > 3)
          .take(updated.length - 24)
          .toList();
      for (final k in keysToDrop) {
        updated.remove(k);
      }
    }
    if (!isClosed) {
      emit(state.copyWith(loadedPages: updated));
    }
  }

  Future<void> selectRiwayah(QiraahRiwayah riwayah) async {
    if (state.activeRiwayah == riwayah) return;
    await _dataSource.saveRiwayah(riwayah);
    emit(state.copyWith(activeRiwayah: riwayah));
  }

  Future<void> toggleShowDiffs() async {
    final next = !state.showDiffsWithCounterpart;
    await _dataSource.saveShowQiraatDiffs(next);
    emit(state.copyWith(showDiffsWithCounterpart: next));
  }

  Future<List<AyahDiffSummary>> getPageDiffs(int pageNumber) {
    return _dataSource.getPageDiffs(pageNumber);
  }

  Future<List<AyahDiffSummary>> getAllDiffs({int? surahNumber}) {
    return _dataSource.getAllDiffs(surahNumber: surahNumber);
  }

  Future<String?> getOfflineMuyassarTafseer(int surahNumber, int ayahNumber) {
    return _dataSource.getOfflineMuyassarTafseer(surahNumber, ayahNumber);
  }

  Future<List<OfflineTafseerSearchHit>> searchOfflineTafseerFts(
    String query, {
    bool tafseerOnly = false,
  }) {
    return _dataSource.searchQuranAndTafseerFts(query, tafseerOnly: tafseerOnly);
  }
}
