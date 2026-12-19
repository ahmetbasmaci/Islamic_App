import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:zad_almumin/core/extentions/dart_extention.dart';

import '../../../../../core/utils/resources/app_constants.dart';
import '../../../../../core/utils/params/params.dart';
import '../../../tafseer.dart';

part 'tafseer_state.dart';

class TafseerCubit extends Cubit<TafseerState> {
  final TafseerGetAllManagerUseCase getAllTafseersUseCase;
  final TafseerSaveSelectedIdUseCase tafseerSaveSelectedIdUseCase;
  final TafseerGetSelectedTafseerId tafseerGetSelectedTafseerId;
  final TafseerGetTafseerDataUseCase tafseerGetTafseerDataUseCase;

  TafseerCubit({
    required this.getAllTafseersUseCase,
    required this.tafseerSaveSelectedIdUseCase,
    required this.tafseerGetSelectedTafseerId,
    required this.tafseerGetTafseerDataUseCase,
  }) : super(TafseerState.init()) {
    //initTafseerPage();
  }

  int get selectedTafseerId => _resolveIdForCurrentLocale(state.selectedTafseerId);

  int _resolveIdForCurrentLocale(SelectedTafseerIdModel idModel) {
    final isArabic = state.locale.isNotEmpty
        ? state.locale == 'ar'
        : AppConstants.context.isArabicLang;
    return isArabic ? idModel.arabicId : idModel.englishId;
  }

  Future<List<TafseerManagerModel>> _getTafseers({String? newLocale}) async {
    var result = await getAllTafseersUseCase.call(NoParams());
    List<TafseerManagerModel> tafseers = result.fold(
      (l) => [],
      (r) {
        newLocale ??= state.locale.isNotEmpty ? state.locale : AppConstants.context.localeCode;
        return r.where((element) => element.language == newLocale).toList();
      },
    );

    return tafseers;
  }

  void selectTafseer(TafseerManagerModel tafseerModel) async {
    var selectedTafseerModel = await _updateTafseerData(tafseerModel.id);
    if (AppConstants.context.isArabicLang) {
      emit(
        state.copyWith(
          tafseerDataModel: selectedTafseerModel,
          selectedTafseerId: state.selectedTafseerId.copyWith(arabicId: tafseerModel.id),
        ),
      );
    } else
      emit(
        state.copyWith(
          tafseerDataModel: selectedTafseerModel,
          selectedTafseerId: state.selectedTafseerId.copyWith(englishId: tafseerModel.id),
        ),
      );

    tafseerSaveSelectedIdUseCase.call(TafseerIdModelParams(tafseerIdModel: state.selectedTafseerId));
  }

  Future<void> initTafseerPage() async {
    final tafseers = await _getTafseers();
    final savedTafseerId = await _getSavedSelectedTafseerId();
    final targetId = _resolveIdForCurrentLocale(savedTafseerId);
    final selectedTafseerModel = targetId > 0
        ? await _updateTafseerData(targetId)
        : TafseersDataModel.init();
    emit(
      state.copyWith(
        tafseerModels: tafseers,
        selectedTafseerId: savedTafseerId,
        tafseerDataModel: selectedTafseerModel,
      ),
    );
  }

  Future<SelectedTafseerIdModel> _getSavedSelectedTafseerId() async {
    var result = await tafseerGetSelectedTafseerId.call(NoParams());
    return result.fold((l) => const SelectedTafseerIdModel.init(), (r) => r);
  }

  Future<TafseersDataModel> _updateTafseerData(int tafseerId) async {
    // Embedded default offline Tafseer Al-Jalalayn (id = 2) is served directly
    // from SQLite (`mushaf_qiraat_v4.db`) unless a separate file was downloaded.
    if (tafseerId == SelectedTafseerIdModel.defaultArabicTafseerId) {
      final result = await tafseerGetTafseerDataUseCase.call(TafseerIdParams(tafseerId: tafseerId));
      return result.fold((_) => TafseersDataModel.init(), (r) => r);
    }

    var result = await tafseerGetTafseerDataUseCase.call(TafseerIdParams(tafseerId: tafseerId));

    TafseersDataModel tafseerDataModel = TafseersDataModel.init();
    result.fold(
      (l) {
        emit(state.copyWith(errorMessage: l.message));
      },
      (r) {
        tafseerDataModel = r;
      },
    );
    return tafseerDataModel;
  }

  Future<void> changeLocale(String newValue) async {
    var tafseers = await _getTafseers(newLocale: newValue);

    emit(state.copyWith(locale: newValue, tafseerModels: tafseers));
  }
}
