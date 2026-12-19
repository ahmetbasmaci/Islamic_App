import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../quran/data/datasources/mushaf_qiraat_data_source.dart';
import '../../../quran/domain/entities/mushaf_page_layout.dart';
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

  Future<void> init({int? initialSurahNumber}) async {
    emit(state.copyWith(isLoading: true));
    final qariPairs = _rulesDataSource.getQariPairs();
    final principles = _rulesDataSource.getPrinciplesForQari('asim');
    final surahs = await _mushafDataSource.getSurahsWithDiffs();

    final targetSurah = initialSurahNumber ??
        (surahs.any((s) => s.surahNumber == 2)
            ? 2
            : (surahs.isNotEmpty ? surahs.first.surahNumber : null));

    final words = targetSurah != null
        ? await _mushafDataSource.getWordDiffsForSurah(targetSurah)
        : await _mushafDataSource.getAllWordDiffs();

    emit(state.copyWith(
      qariPairs: qariPairs,
      selectedQariId: 'asim',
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
        ? await _mushafDataSource.getAllWordDiffs()
        : await _mushafDataSource.getWordDiffsForSurah(surahNumber);
    emit(state.copyWith(wordDiffs: words, isLoading: false));
  }

  void updateSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }
}
