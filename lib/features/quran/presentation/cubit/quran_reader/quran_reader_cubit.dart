import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:zad_almumin/core/extentions/enum_extentions.dart';
import 'package:zad_almumin/features/quran/quran.dart';

import '../../../../../core/utils/enums/enums.dart';

part 'quran_reader_state.dart';

class QuranReaderCubit extends Cubit<QuranReaderState> {
  final IQuranDataRepository quranDataRepository;
  QuranReaderCubit({required this.quranDataRepository}) : super(const QuranReaderState.init()) {
    updateQuranReader(readSavedReader);
  }

  void updateQuranReader(QuranReader quranReader) {
    saveReader(quranReader);
    emit(QuranReaderState(selectedQuranReader: quranReader));
  }

  /// Ensures the selected reciter matches the active Mushaf Riwayah (Hafs vs Shu'bah).
  void syncForRiwayah(QiraahRiwayah riwayah) {
    if (state.selectedQuranReader.supportedRiwayah == riwayah) return;
    final matching = readersForRiwayah(riwayah);
    if (matching.isNotEmpty) {
      updateQuranReader(matching.first);
    }
  }

  void saveReader(QuranReader quranReader) {
    quranDataRepository.savedSelectedReader(quranReader);
  }

  QuranReader get readSavedReader {
    QuranReader selectedQuranReader = QuranReader.yaserAldosary;
    final result = quranDataRepository.getSavedSelectedReader;
    result.fold(
      (l) => null,
      (savedReader) {
        selectedQuranReader = savedReader;
      },
    );
    return selectedQuranReader;
  }

  List<QuranReader> readersForRiwayah(QiraahRiwayah riwayah) {
    final list = QuranReadersExtentions.readersForRiwayah(riwayah);
    try {
      list.sort((a, b) => a.translatedName.compareTo(b.translatedName));
    } catch (_) {}
    return list;
  }

  List<QuranReader> get sortedQuranReader => readersForRiwayah(QiraahRiwayah.hafsAsim);
}
