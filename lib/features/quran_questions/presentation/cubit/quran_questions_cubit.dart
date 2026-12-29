import 'dart:math';

import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:zad_almumin/core/services/app_review_service.dart';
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

  /// Exact Madinah Mushaf page count per Juz (1..30).
  static int maxPagesInJuz(int juz) {
    switch (juz) {
      case 1:
      case 3:
      case 7:
      case 25:
        return 21;
      case 4:
      case 6:
      case 26:
        return 19;
      case 30:
        return 23;
      default:
        return 20;
    }
  }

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
    if (newPageTp < newVal) {
      newPageTp = newVal;
    }

    var result = await quranQuestionSavePageFromUseCase(PageFromParams(pageFrom: newVal));
    result.fold(
      (l) => null,
      (r) {
        emit(state.copyWith(pageFrom: newVal, pageTo: newPageTp));
      },
    );
  }

  void changeJuzFrom(int newVal) async {
    int newJuzTo = state.juzTo;
    if (newJuzTo < newVal) {
      newJuzTo = newVal.clamp(1, 30);
    }
    var result = await quranQuestionSaveJuzFromUseCase(JuzFromParams(juzFrom: newVal));
    result.fold(
      (l) => null,
      (r) {
        emit(state.copyWith(juzFrom: newVal, juzTo: newJuzTo));
      },
    );
  }

  void changePageTo(int newVal) async {
    var result = await quranQuestionSavePageToUseCase(PageToParams(pageTo: newVal));
    result.fold(
      (l) => null,
      (r) => emit(state.copyWith(pageTo: newVal)),
    );
  }

  void changeJuzTo(int newVal) async {
    var result = await quranQuestionSaveJuzToUseCase(JuzToParams(juzTo: newVal));
    result.fold(
      (l) => null,
      (r) => emit(state.copyWith(juzTo: newVal)),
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
    final juzOptions = _buildJuzOptions(ayah);

    emit(
      state.copyWith(
        successQuestionAyah: ayah,
        buttonModels: juzOptions,
        answerStep: QuizAnswerStep.selectJuz,
        juzAnsweredCorrectly: false,
        clearWrongPickedJuz: true,
        clearWrongPickedPage: true,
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
      (ayah) => newAyah = ayah,
    );
    return newAyah;
  }

  void getNextQuestion() {
    final questionNumber = increaseQuestionCounter();
    final newAyah = _fetchRandomAyah();
    final juzOptions = _buildJuzOptions(newAyah);
    emit(
      state.copyWith(
        isLoading: false,
        isPressed: false,
        answerStep: QuizAnswerStep.selectJuz,
        juzAnsweredCorrectly: false,
        clearWrongPickedJuz: true,
        clearWrongPickedPage: true,
        ayahsAnswerStates: AyahsAnswerStates.none,
        quastionNumber: questionNumber,
        successQuestionAyah: newAyah,
        buttonModels: juzOptions,
      ),
    );
  }

  /// Step 1 options: 4 unique Juz choices strictly including [ayah.juz].
  List<QuranQuestionBottonModel> _buildJuzOptions(Ayah ayah) {
    final correctJuz = ayah.juz.clamp(1, 30);
    final rng = Random();
    final used = <int>{correctJuz};
    final list = <QuranQuestionBottonModel>[
      QuranQuestionDefaultBottonModel(juz: correctJuz, page: ayah.page.clamp(1, 23)),
    ];

    int attempts = 0;
    while (list.length < 4 && attempts < 100) {
      attempts++;
      final delta = rng.nextInt(9) - 4; // -4..+4
      final candidate = (correctJuz + (delta == 0 ? (rng.nextBool() ? 1 : -1) : delta)).clamp(1, 30);
      if (used.add(candidate)) {
        list.add(QuranQuestionDefaultBottonModel(juz: candidate, page: 1));
      }
    }
    for (int offset = 1; list.length < 4 && offset <= 30; offset++) {
      final candidate = ((correctJuz - 1 + offset) % 30) + 1;
      if (used.add(candidate)) {
        list.add(QuranQuestionDefaultBottonModel(juz: candidate, page: 1));
      }
    }
    list.shuffle(rng);
    return list;
  }

  /// Step 2 options: 4 unique Page-within-Juz choices strictly including [ayah.page].
  List<QuranQuestionBottonModel> _buildPageOptions(Ayah ayah) {
    final correctJuz = ayah.juz.clamp(1, 30);
    final maxPage = maxPagesInJuz(correctJuz);
    final correctPage = ayah.page.clamp(1, maxPage);
    final rng = Random();
    final used = <int>{correctPage};
    final list = <QuranQuestionBottonModel>[
      QuranQuestionDefaultBottonModel(juz: correctJuz, page: correctPage),
    ];

    int attempts = 0;
    while (list.length < 4 && attempts < 100) {
      attempts++;
      final delta = rng.nextInt(9) - 4;
      final candidate =
          (correctPage + (delta == 0 ? (rng.nextBool() ? 1 : -1) : delta)).clamp(1, maxPage);
      if (used.add(candidate)) {
        list.add(QuranQuestionDefaultBottonModel(juz: correctJuz, page: candidate));
      }
    }
    for (int offset = 1; list.length < 4 && offset <= maxPage; offset++) {
      final candidate = ((correctPage - 1 + offset) % maxPage) + 1;
      if (used.add(candidate)) {
        list.add(QuranQuestionDefaultBottonModel(juz: correctJuz, page: candidate));
      }
    }
    list.shuffle(rng);
    return list;
  }

  /// Unified Step 1 handler: checks the user's selected Juz.
  /// - If correct and [QuestionType.ayahInJuzAndPage], advances seamlessly to Step 2 (select Page).
  /// - If correct and [QuestionType.surahInJuz], completes question with +1 score.
  /// - If wrong, completes question and reveals the exact correct Juz & Page.
  void submitJuzAnswer(int selectedJuz) {
    if (state.answerStep != QuizAnswerStep.selectJuz) return;

    final correctJuz = state.successQuestionAyah.juz;
    final isJuzCorrect = selectedJuz == correctJuz;

    if (isJuzCorrect) {
      if (state.questionType == QuestionType.surahInJuz) {
        final updatedButtons = state.buttonModels.map((m) {
          return m.juz == correctJuz
              ? QuranQuestionCurrectBottonModel(juz: m.juz, page: m.page)
              : m;
        }).toList(growable: false);

        emit(
          state.copyWith(
            selectedDropDownAnswerJuz: selectedJuz,
            buttonModels: updatedButtons,
            answerStep: QuizAnswerStep.completed,
            juzAnsweredCorrectly: true,
            isPressed: true,
            ayahsAnswerStates: AyahsAnswerStates.currect,
            trueAnswersCounter: increaseTrueAnswerCounter(),
          ),
        );
      } else {
        // Advance to Step 2: Page selection within this verified Juz!
        final pageOptions = _buildPageOptions(state.successQuestionAyah);
        emit(
          state.copyWith(
            selectedDropDownAnswerJuz: selectedJuz,
            buttonModels: pageOptions,
            answerStep: QuizAnswerStep.selectPage,
            juzAnsweredCorrectly: true,
            isPressed: false,
            ayahsAnswerStates: AyahsAnswerStates.none,
          ),
        );
      }
      return;
    }

    // Wrong Juz -> end question & highlight wrong + actual correct Juz
    final updatedButtons = state.buttonModels.map((m) {
      if (m.juz == selectedJuz) {
        return QuranQuestionWrongBottonModel(juz: m.juz, page: m.page);
      }
      if (m.juz == correctJuz) {
        return QuranQuestionCurrectBottonModel(juz: m.juz, page: m.page);
      }
      return m;
    }).toList(growable: false);

    emit(
      state.copyWith(
        selectedDropDownAnswerJuz: selectedJuz,
        wrongPickedJuz: selectedJuz,
        buttonModels: updatedButtons,
        answerStep: QuizAnswerStep.completed,
        juzAnsweredCorrectly: false,
        isPressed: true,
        ayahsAnswerStates: AyahsAnswerStates.wrong,
        wrongAnwersCounter: increaseWrongAnswerCounter(),
      ),
    );
  }

  /// Unified Step 2 handler: checks the user's selected Page within the already-verified Juz.
  void submitPageAnswer(int selectedPage) {
    if (state.answerStep != QuizAnswerStep.selectPage) return;

    final correctPage = state.successQuestionAyah.page;
    final isPageCorrect = selectedPage == correctPage;

    final updatedButtons = state.buttonModels.map((m) {
      if (m.page == selectedPage) {
        return isPageCorrect
            ? QuranQuestionCurrectBottonModel(juz: m.juz, page: m.page)
            : QuranQuestionWrongBottonModel(juz: m.juz, page: m.page);
      }
      if (!isPageCorrect && m.page == correctPage) {
        return QuranQuestionCurrectBottonModel(juz: m.juz, page: m.page);
      }
      return m;
    }).toList(growable: false);

    emit(
      state.copyWith(
        selectedDropDownAnswerPage: selectedPage,
        wrongPickedPage: isPageCorrect ? null : selectedPage,
        buttonModels: updatedButtons,
        answerStep: QuizAnswerStep.completed,
        isPressed: true,
        ayahsAnswerStates: isPageCorrect ? AyahsAnswerStates.currect : AyahsAnswerStates.wrong,
        trueAnswersCounter:
            isPageCorrect ? increaseTrueAnswerCounter() : state.trueAnswersCounter,
        wrongAnwersCounter:
            isPageCorrect ? state.wrongAnwersCounter : increaseWrongAnswerCounter(),
      ),
    );
    if (isPageCorrect && state.trueAnswersCounter > 0 && state.trueAnswersCounter % 3 == 0) {
      unawaited(
        GetItManager.instance.appReviewService
            .recordMilestone(ReviewMilestone.quranQuizMilestone),
      );
    }
  }

  /// Called when tapping one of the 4 quick-choice buttons in Step 1 or Step 2.
  void buttonAnswerPressed(QuranQuestionBottonModel model) {
    if (state.answerStep == QuizAnswerStep.selectJuz) {
      submitJuzAnswer(model.juz);
    } else if (state.answerStep == QuizAnswerStep.selectPage) {
      submitPageAnswer(model.page);
    }
  }

  void dropDownAnswerPressed() {
    if (state.answerStep == QuizAnswerStep.selectJuz) {
      submitJuzAnswer(state.selectedDropDownAnswerJuz);
    } else if (state.answerStep == QuizAnswerStep.selectPage) {
      submitPageAnswer(state.selectedDropDownAnswerPage);
    }
  }

  int increaseTrueAnswerCounter() => state.trueAnswersCounter + 1;
  int increaseWrongAnswerCounter() => state.wrongAnwersCounter + 1;
  int increaseQuestionCounter() => state.quastionNumber + 1;
}
