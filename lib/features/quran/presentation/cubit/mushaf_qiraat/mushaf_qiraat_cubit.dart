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

  Future<void> ensurePageLoaded(int pageNumber) async {
    if (pageNumber < 1 || pageNumber > 604) return;
    if (state.loadedPages.containsKey(pageNumber)) {
      unawaited(_prefetch(pageNumber));
      return;
    }
    if (_inFlightPages.contains(pageNumber)) return;
    _inFlightPages.add(pageNumber);

    try {
      final layout = await _dataSource.getPageLayout(pageNumber);
      final updated = Map<int, MushafPageLayout>.from(state.loadedPages)
        ..[pageNumber] = layout;
      // Keep cubit state memory bounded to 16 recently visited pages
      if (updated.length > 16) {
        final keysToDrop = updated.keys.take(updated.length - 16).toList();
        for (final k in keysToDrop) {
          if ((k - pageNumber).abs() > 2) updated.remove(k);
        }
      }
      emit(state.copyWith(loadedPages: updated));
      unawaited(_prefetch(pageNumber));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
    } finally {
      _inFlightPages.remove(pageNumber);
    }
  }

  Future<void> _prefetch(int pageNumber) async {
    await _dataSource.prefetchAdjacent(pageNumber);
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
}
