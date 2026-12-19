import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:zad_almumin/core/utils/params/params.dart';
import 'package:zad_almumin/src/injection_container.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../quran/quran.dart';
import '../../quran_questions.dart';

part 'quran_questions_state.dart';

class QuranQuestionsCubit extends Cubit<QuranQuestionsState> {
  final QuranQuestionGetRandomAyahUseCase quranQuestionGetRandomAyahUseCase;
  final QuranQuestionGetJuzToUseCase quranQuestionGetJuzToUseCase;
  final QuranQuestionSaveJuzToUseCase quranQuestionSaveJuzToUseCase;
  final QuranQuestionGetJuzFromUseCase quranQuestionGetJuzFromUseCase;
  final QuranQuestionSaveJuzFromUseCase quranQuestionSaveJuzFromUseCase;
  final QuranQuestionGetPageToUseCase quranQuestionGetPageToUseCase;
  final QuranQuestionSavePageToUseCase quranQuestionSavePageToUseCase;
  final QuranQuestionGetPageFromUseCase quranQuestionGetPageFromUseCase;
  final QuranQuestionSavePageFromUseCase quranQuestionSavePageFromUseCase;
  final QuranQuestionGetAnswerTypeUseCase quranQuestionGetAnswerTypeUseCase;
  final QuranQuestionSaveAnswerTypeUseCase quranQuestionSaveAnswerTypeUseCase;
  final QuranQuestionSaveQuestionTypeUseCase quranQuestionSaveQuestionTypeUseCase;
  final QuranQuestionGetQuestionTypeUseCase quranQuestionGetQuestionTypeUseCase;
  final Future<void> Function()? _ensureDataLoaded;

  List<QuranQuestionBottonModel> get quranQuestionButtonModels => state.buttonModels;

  QuranQuestionsCubit({
    required this.quranQuestionGetRandomAyahUseCase,
    required this.quranQuestionGetJuzToUseCase,
    required this.quranQuestionSaveJuzToUseCase,
    required this.quranQuestionGetJuzFromUseCase,
    required this.quranQuestionSaveJuzFromUseCase,
    required this.quranQuestionGetPageToUseCase,
    required this.quranQuestionSavePageToUseCase,
    required this.quranQuestionGetPageFromUseCase,
    required this.quranQuestionSavePageFromUseCase,
    required this.quranQuestionGetAnswerTypeUseCase,
    required this.quranQuestionSaveAnswerTypeUseCase,
    required this.quranQuestionSaveQuestionTypeUseCase,
    required this.quranQuestionGetQuestionTypeUseCase,
    Future<void> Function()? ensureDataLoaded,
  })  : _ensureDataLoaded = ensureDataLoaded,
        super(QuranQuestionsState.init()) {
    updateAyah();
  }

  void changePageFrom(int newVal) async {
    int newPageTp = state.pageTo;
    if (newPageTp <= newVal) {
      newPageTp = newVal + 1;
      if (newPageTp > 20) {
        newPageTp = 20;
        newVal = newPageTp - 1;
      }
    }

    var result = await quranQuestionSavePageFromUseCase(PageFromParams(pageFrom: newVal));
    result.fold(
      (l) => null,
      (r) {
        emit(
          state.copyWith(
            pageFrom: newVal,
            pageTo: newPageTp,
          ),
        );
      },
    );
  }

  void changeJuzFrom(int newVal) async {
    int newJuzTo = state.juzTo;
    if (newJuzTo < newVal) {
      newJuzTo = newVal;
      if (newJuzTo > 30) {
        newJuzTo = 30;
        newVal = newJuzTo;
      }
    }
    var result = await quranQuestionSaveJuzFromUseCase(JuzFromParams(juzFrom: newVal));
    result.fold(
      (l) => null,
      (r) {
        emit(
          state.copyWith(
            juzFrom: newVal,
            juzTo: newJuzTo,
          ),
        );
      },
    );
  }

  void changePageTo(int newVal) async {
    var result = await quranQuestionSavePageToUseCase(PageToParams(pageTo: newVal));
    result.fold(
      (l) => null,
      (r) {
        emit(state.copyWith(pageTo: newVal));
      },
    );
  }

  void changeJuzTo(int newVal) async {
    var result = await quranQuestionSaveJuzToUseCase(JuzToParams(juzTo: newVal));
    result.fold(
      (l) => null,
      (r) {
        emit(state.copyWith(juzTo: newVal));
      },
    );
  }

  void changeAnswerType(AyahsAnswersType newVal) async {
    var result = quranQuestionSaveAnswerTypeUseCase(AnswerTypeParams(answerType: newVal));
    result.then((value) {
      if (value.isRight() && !isClosed) {
        emit(state.copyWith(answersType: newVal));
      }
    });
  }

  void changeQuestionType(QuestionType newVal) {
    var result = quranQuestionSaveQuestionTypeUseCase(QuestionTypeParams(questionType: newVal));
    result.then((value) {
      if (value.isRight() && !isClosed) {
        emit(state.copyWith(questionType: newVal));
      }
    });
  }

  void updateSelectedDropDownAnswerJuz(int newVal) {
    emit(state.copyWith(selectedDropDownAnswerJuz: newVal));
  }

  void updateSelectedDropDownAnswerPage(int newVal) {
    emit(state.copyWith(selectedDropDownAnswerPage: newVal));
  }

  Future<void> updateAyah() async {
    if (!state.isLoading) {
      emit(state.copyWith(isLoading: true));
    }
    await (_ensureDataLoaded?.call() ?? GetItManager.instance.ensureQuranQuestionsLoaded());
    if (isClosed) return;

    final ayah = _fetchRandomAyah();
    final options = getRandomJuzAndPages(ayah);

    emit(
      state.copyWith(
        successQuestionAyah: ayah,
        buttonModels: options,
        isLoading: false,
        isPressed: false,
        ayahsAnswerStates: AyahsAnswerStates.none,
      ),
    );
  }

  Ayah _fetchRandomAyah() {
    Ayah newAyah = Ayah.empty();
    final result = quranQuestionGetRandomAyahUseCase(
      GetRandomStartAyahParams(
        juzFrom: state.juzFrom,
        juzTo: state.juzTo,
        pageFrom: state.pageFrom,
        pageTo: state.pageTo,
      ),
    );
    result.fold(
      (failure) {
        emit(state.copyWith(errorMessage: failure.toString(), isLoading: false));
        newAyah = Ayah.empty();
      },
      (ayah) {
        newAyah = ayah;
      },
    );
    return newAyah;
  }

  void getNextQuestion() {
    final questionNumber = increaseQuestionCounter();
    final newAyah = _fetchRandomAyah();
    final options = getRandomJuzAndPages(newAyah);
    emit(
      state.copyWith(
        isLoading: false,
        isPressed: false,
        ayahsAnswerStates: AyahsAnswerStates.none,
        quastionNumber: questionNumber,
        successQuestionAyah: newAyah,
        buttonModels: options,
      ),
    );
  }

  /// Generates 4 unique, valid multiple-choice options (1 correct + 3 distinct distractors)
  /// with juz in [1..30] and page in [1..20].
  List<QuranQuestionBottonModel> getRandomJuzAndPages(Ayah newAyah) {
    final correctJuz = newAyah.juz.clamp(1, 30);
    final correctPage = newAyah.page.clamp(1, 20);
    final rng = Random();

    final seenKeys = <String>{'$correctJuz:$correctPage'};
    final usedJuz = <int>{correctJuz};
    final list = <QuranQuestionBottonModel>[
      QuranQuestionDefaultBottonModel(juz: correctJuz, page: correctPage),
    ];

    int attempts = 0;
    while (list.length < 4 && attempts < 120) {
      attempts++;
      final juzDelta = rng.nextInt(7) - 3; // -3..+3
      final pageDelta = rng.nextInt(7) - 3;
      final candidateJuz = (correctJuz + (juzDelta == 0 ? (rng.nextBool() ? 1 : -1) : juzDelta))
          .clamp(1, 30);
      final candidatePage =
          (correctPage + (pageDelta == 0 ? (rng.nextBool() ? 1 : -1) : pageDelta)).clamp(1, 20);

      // For surahInJuz questions, ensure every option has a distinct Juz.
      if (state.questionType == QuestionType.surahInJuz && usedJuz.contains(candidateJuz)) {
        continue;
      }

      final key = '$candidateJuz:$candidatePage';
      if (seenKeys.add(key)) {
        usedJuz.add(candidateJuz);
        list.add(QuranQuestionDefaultBottonModel(juz: candidateJuz, page: candidatePage));
      }
    }

    // Deterministic fallback if random attempts somehow fall short
    for (int offset = 1; list.length < 4 && offset <= 30; offset++) {
      final j = ((correctJuz - 1 + offset) % 30) + 1;
      final p = ((correctPage - 1 + offset) % 20) + 1;
      final key = '$j:$p';
      if (seenKeys.add(key)) {
        list.add(QuranQuestionDefaultBottonModel(juz: j, page: p));
      }
    }

    list.shuffle(rng);
    return list;
  }

  void buttonAnswerPressed(QuranQuestionBottonModel quranQuestionButtonModel) {
    if (state.isPressed) return;

    final isAnswerCorrect = _checkAnswer(
      quranQuestionButtonModel.juz,
      quranQuestionButtonModel.page,
    );

    final updatedModels = state.buttonModels.map((model) {
      final isTapped = model.juz == quranQuestionButtonModel.juz &&
          model.page == quranQuestionButtonModel.page;
      if (isTapped) {
        return isAnswerCorrect
            ? QuranQuestionCurrectBottonModel(juz: model.juz, page: model.page)
            : QuranQuestionWrongBottonModel(juz: model.juz, page: model.page);
      }
      if (!isAnswerCorrect && _checkAnswer(model.juz, model.page)) {
        return QuranQuestionCurrectBottonModel(juz: model.juz, page: model.page);
      }
      return model;
    }).toList(growable: false);

    final trueAnswersCounter =
        isAnswerCorrect ? increaseTrueAnswerCounter() : state.trueAnswersCounter;
    final wrongAnwersCounter =
        isAnswerCorrect ? state.wrongAnwersCounter : increaseWrongAnswerCounter();

    emit(
      state.copyWith(
        buttonModels: updatedModels,
        isPressed: true,
        ayahsAnswerStates: isAnswerCorrect ? AyahsAnswerStates.currect : AyahsAnswerStates.wrong,
        trueAnswersCounter: trueAnswersCounter,
        wrongAnwersCounter: wrongAnwersCounter,
      ),
    );
  }

  void dropDownAnswerPressed() {
    if (state.isPressed) return;

    final isAnswerCorrect = _checkAnswer(
      state.selectedDropDownAnswerJuz,
      state.selectedDropDownAnswerPage,
    );

    final trueAnswersCounter =
        isAnswerCorrect ? increaseTrueAnswerCounter() : state.trueAnswersCounter;
    final wrongAnwersCounter =
        isAnswerCorrect ? state.wrongAnwersCounter : increaseWrongAnswerCounter();

    emit(
      state.copyWith(
        isPressed: true,
        ayahsAnswerStates: isAnswerCorrect ? AyahsAnswerStates.currect : AyahsAnswerStates.wrong,
        trueAnswersCounter: trueAnswersCounter,
        wrongAnwersCounter: wrongAnwersCounter,
      ),
    );
  }

  bool _checkAnswer(int juz, int page) {
    final isJuzMatched = juz == state.successQuestionAyah.juz;
    if (state.questionType == QuestionType.ayahInJuzAndPage) {
      final isPageMatched = page == state.successQuestionAyah.page;
      return isJuzMatched && isPageMatched;
    } else if (state.questionType == QuestionType.surahInJuz) {
      return isJuzMatched;
    }
    return false;
  }

  int increaseTrueAnswerCounter() => state.trueAnswersCounter + 1;
  int increaseWrongAnswerCounter() => state.wrongAnwersCounter + 1;
  int increaseQuestionCounter() => state.quastionNumber + 1;
}
