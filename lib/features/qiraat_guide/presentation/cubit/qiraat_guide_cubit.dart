import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../quran/data/datasources/mushaf_qiraat_data_source.dart';
import '../../../quran/domain/entities/mushaf_page_layout.dart';
import '../../../quran/domain/entities/qiraah_riwayah.dart';
import '../../data/datasources/qiraat_rules_local_data_source.dart';
import '../../domain/entities/qiraat_guide_entities.dart';

part 'qiraat_guide_state.dart';

class QiraatGuideCubit extends Cubit<QiraatGuideState> {
  final IQiraatRulesDataSource _rulesDataSource;
  final IMushafQiraatDataSource _mushafDataSource;

  QiraatGuideCubit({
    required IQiraatRulesDataSource rulesDataSource,
    required IMushafQiraatDataSource mushafDataSource,
  })  : _rulesDataSource = rulesDataSource,
        _mushafDataSource = mushafDataSource,
        super(QiraatGuideState.initial());

  Future<void> init({
    int? initialSurahNumber,
    QiraahRiwayah? primaryRiwayah,
    QiraahRiwayah? secondaryRiwayah,
  }) async {
    final p = primaryRiwayah ?? _mushafDataSource.getSavedRiwayah();
    final s = secondaryRiwayah ?? _mushafDataSource.getSavedCompareRiwayah(p);
    final qariId = RiwayahCatalog.byType(p).imam == QiraahImam.nafi ? 'nafi' : 'asim';
    await _loadPair(
      qariId: qariId,
      primary: p,
      secondary: s == p ? RiwayahCatalog.byType(p).counterpart : s,
      surahNumber: initialSurahNumber,
    );
  }

  Future<void> selectQariPair(String qariId) async {
    final pairs = _rulesDataSource.getQariPairs();
    final matches = pairs.where((q) => q.id == qariId && q.isAvailable);
    if (matches.isEmpty) return;
    final pair = matches.first;
    final p = pair.primaryRiwayah ?? QiraahRiwayah.hafsAsim;
    final s = pair.secondaryRiwayah ?? QiraahRiwayah.shubahAsim;
    await _loadPair(
      qariId: pair.id,
      primary: p,
      secondary: s,
      surahNumber: state.selectedSurahNumber,
    );
  }

  Future<void> selectCustomPair(QiraahRiwayah primary, QiraahRiwayah secondary) async {
    if (primary == secondary) {
      secondary = RiwayahCatalog.byType(primary).counterpart;
    }
    final qariId = RiwayahCatalog.byType(primary).imam == QiraahImam.nafi ? 'nafi' : 'asim';
    await _loadPair(
      qariId: qariId,
      primary: primary,
      secondary: secondary,
      surahNumber: state.selectedSurahNumber,
    );
  }

  Future<void> _loadPair({
    required String qariId,
    required QiraahRiwayah primary,
    required QiraahRiwayah secondary,
    int? surahNumber,
  }) async {
    emit(state.copyWith(isLoading: true));
    final qariPairs = _rulesDataSource.getQariPairs();
    final principles = _rulesDataSource.getPrinciplesForQari(qariId);
    final surahs = await _mushafDataSource.getSurahsWithDiffs(
      primary: primary,
      secondary: secondary,
    );

    final targetSurah = (surahNumber != null &&
            surahs.any((s) => s.surahNumber == surahNumber))
        ? surahNumber
        : (surahs.any((s) => s.surahNumber == 2)
            ? 2
            : (surahs.isNotEmpty ? surahs.first.surahNumber : null));

    final words = targetSurah != null
        ? await _mushafDataSource.getWordDiffsForSurah(
            targetSurah,
            primary: primary,
            secondary: secondary,
          )
        : await _mushafDataSource.getAllWordDiffs(
            primary: primary,
            secondary: secondary,
          );

    emit(state.copyWith(
      qariPairs: qariPairs,
      selectedQariId: qariId,
      primaryRiwayah: primary,
      secondaryRiwayah: secondary,
      principles: principles,
      surahsWithDiffs: surahs,
      selectedSurahNumber: targetSurah,
      wordDiffs: words,
      isLoading: false,
    ));
  }

  Future<void> selectSurah(int? surahNumber) async {
    emit(state.copyWith(
      isLoading: true,
      selectedSurahNumber: surahNumber,
      clearSurahSelection: surahNumber == null,
    ));
    final words = surahNumber == null
        ? await _mushafDataSource.getAllWordDiffs(
            primary: state.primaryRiwayah,
            secondary: state.secondaryRiwayah,
          )
        : await _mushafDataSource.getWordDiffsForSurah(
            surahNumber,
            primary: state.primaryRiwayah,
            secondary: state.secondaryRiwayah,
          );
    emit(state.copyWith(wordDiffs: words, isLoading: false));
  }

  void updateSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }
}
