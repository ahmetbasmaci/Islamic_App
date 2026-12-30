import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';

import '../../../data/datasources/mushaf_qiraat_data_source.dart';
import '../../../domain/entities/mushaf_page_layout.dart';
import '../../../domain/entities/mutashabih_entry.dart';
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
    final compare = _dataSource.getSavedCompareRiwayah(riwayah);
    final showDiffs = _dataSource.getSavedShowQiraatDiffs();
    final showTajweed = _dataSource.getSavedShowTajweedColors();
    final paperTheme = _dataSource.getSavedPaperTheme();
    final largeTextMode = _dataSource.getSavedLargeTextMode();
    emit(state.copyWith(
      activeRiwayah: riwayah,
      compareRiwayah: compare,
      showDiffsWithCounterpart: showDiffs,
      showTajweedColors: showTajweed,
      paperTheme: paperTheme,
      largeTextMode: largeTextMode,
    ));
  }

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
    final nextCompare = state.compareRiwayah == riwayah
        ? state.activeRiwayah
        : state.compareRiwayah;
    await _dataSource.saveRiwayah(riwayah);
    await _dataSource.saveCompareRiwayah(nextCompare);
    emit(state.copyWith(
      activeRiwayah: riwayah,
      compareRiwayah: nextCompare,
    ));
  }

  Future<void> selectCompareRiwayah(QiraahRiwayah compare) async {
    if (compare == state.activeRiwayah || state.compareRiwayah == compare) return;
    await _dataSource.saveCompareRiwayah(compare);
    emit(state.copyWith(compareRiwayah: compare));
  }

  Future<void> selectRiwayahPair(QiraahRiwayah active, QiraahRiwayah compare) async {
    if (active == compare) {
      compare = RiwayahCatalog.byType(active).counterpart;
    }
    await _dataSource.saveRiwayah(active);
    await _dataSource.saveCompareRiwayah(compare);
    emit(state.copyWith(
      activeRiwayah: active,
      compareRiwayah: compare,
    ));
  }

  Future<void> selectPaperTheme(MushafPaperTheme theme) async {
    if (state.paperTheme == theme) return;
    await _dataSource.savePaperTheme(theme);
    emit(state.copyWith(paperTheme: theme));
  }

  Future<void> toggleLargeTextMode() async {
    final next = !state.largeTextMode;
    await _dataSource.saveLargeTextMode(next);
    emit(state.copyWith(largeTextMode: next));
  }

  Future<void> toggleShowDiffs() async {
    final next = !state.showDiffsWithCounterpart;
    await _dataSource.saveShowQiraatDiffs(next);
    emit(state.copyWith(showDiffsWithCounterpart: next));
  }

  Future<void> toggleShowTajweedColors() async {
    final next = !state.showTajweedColors;
    await _dataSource.saveShowTajweedColors(next);
    emit(state.copyWith(showTajweedColors: next));
  }

  void cycleMemorizationMode() {
    final modes = MemorizationMaskMode.values;
    final nextIdx = (modes.indexOf(state.memorizationMode) + 1) % modes.length;
    emit(state.copyWith(
      memorizationMode: modes[nextIdx],
      revealedMemorizationKeys: const <String>{},
    ));
  }

  void setMemorizationMode(MemorizationMaskMode mode) {
    emit(state.copyWith(
      memorizationMode: mode,
      revealedMemorizationKeys: const <String>{},
    ));
  }

  void toggleRevealMemorizationWord(MushafWord word) {
    if (!state.isMemorizationActive) return;
    final key = state.memorizationKeyForWord(word);
    final updated = Set<String>.from(state.revealedMemorizationKeys);
    if (updated.contains(key)) {
      updated.remove(key);
    } else {
      updated.add(key);
    }
    emit(state.copyWith(revealedMemorizationKeys: updated));
  }

  void revealAllOnPage(int pageNumber) {
    final layout = getCachedPageSync(pageNumber);
    if (layout == null || !state.isMemorizationActive) return;
    final updated = Set<String>.from(state.revealedMemorizationKeys);
    for (final line in layout.lines) {
      for (final word in line.words) {
        if (!word.isAyahEnd) {
          updated.add(state.memorizationKeyForWord(word));
        }
      }
    }
    emit(state.copyWith(revealedMemorizationKeys: updated));
  }

  void hideAllMemorization() {
    if (state.revealedMemorizationKeys.isEmpty) return;
    emit(state.copyWith(revealedMemorizationKeys: const <String>{}));
  }

  Future<List<AyahDiffSummary>> getPageDiffs(
    int pageNumber, {
    QiraahRiwayah? primary,
    QiraahRiwayah? secondary,
  }) {
    return _dataSource.getPageDiffs(
      pageNumber,
      primary: primary ?? state.activeRiwayah,
      secondary: secondary ?? state.compareRiwayah,
    );
  }

  Future<List<AyahDiffSummary>> getAllDiffs({
    int? surahNumber,
    QiraahRiwayah? primary,
    QiraahRiwayah? secondary,
  }) {
    return _dataSource.getAllDiffs(
      surahNumber: surahNumber,
      primary: primary ?? state.activeRiwayah,
      secondary: secondary ?? state.compareRiwayah,
    );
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

  Future<List<MutashabihEntry>> getMutashabihatForAyah(
    int surahNumber,
    int ayahNumber,
  ) {
    return _dataSource.getMutashabihatForAyah(surahNumber, ayahNumber);
  }

  Future<List<MutashabihEntry>> getMutashabihatList({
    int? surahNumber,
    String? query,
    int limit = 80,
  }) {
    return _dataSource.getMutashabihatList(
      surahNumber: surahNumber,
      query: query,
      limit: limit,
    );
  }

  Future<List<MutashabihEntry>> getRandomMutashabihatForQuiz({int limit = 20}) {
    return _dataSource.getRandomMutashabihatForQuiz(limit: limit);
  }
}
