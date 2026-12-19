part of 'quran_questions_cubit.dart';

enum QuizAnswerStep {
  selectJuz,
  selectPage,
  completed,
}

class QuranQuestionsState extends Equatable {
  final QuestionType questionType;
  final AyahsAnswersType answersType;
  final AyahsAnswerStates ayahsAnswerStates;
  final QuizAnswerStep answerStep;
  final bool juzAnsweredCorrectly;
  final Ayah successQuestionAyah;
  final List<QuranQuestionBottonModel> buttonModels;
  final String errorMessage;
  final bool isLoading;
  final bool isPressed;
  final int quastionNumber;
  final int trueAnswersCounter;
  final int wrongAnwersCounter;
  final int selectedDropDownAnswerPage;
  final int selectedDropDownAnswerJuz;
  final int? wrongPickedJuz;
  final int? wrongPickedPage;
  final int pageFrom;
  final int pageTo;
  final int juzFrom;
  final int juzTo;

  const QuranQuestionsState({
    required this.questionType,
    required this.answersType,
    required this.ayahsAnswerStates,
    required this.answerStep,
    required this.juzAnsweredCorrectly,
    required this.successQuestionAyah,
    required this.buttonModels,
    required this.errorMessage,
    required this.isLoading,
    required this.isPressed,
    required this.quastionNumber,
    required this.trueAnswersCounter,
    required this.wrongAnwersCounter,
    required this.selectedDropDownAnswerPage,
    required this.selectedDropDownAnswerJuz,
    this.wrongPickedJuz,
    this.wrongPickedPage,
    required this.pageFrom,
    required this.pageTo,
    required this.juzFrom,
    required this.juzTo,
  });

  QuranQuestionsState.init()
      : questionType = QuestionType.ayahInJuzAndPage,
        answersType = AyahsAnswersType.dropDownMenu,
        ayahsAnswerStates = AyahsAnswerStates.none,
        answerStep = QuizAnswerStep.selectJuz,
        juzAnsweredCorrectly = false,
        successQuestionAyah = Ayah.empty(),
        buttonModels = const [],
        errorMessage = '',
        isLoading = true,
        isPressed = false,
        quastionNumber = 1,
        trueAnswersCounter = 0,
        wrongAnwersCounter = 0,
        selectedDropDownAnswerPage = 1,
        selectedDropDownAnswerJuz = 1,
        wrongPickedJuz = null,
        wrongPickedPage = null,
        pageFrom = 1,
        pageTo = 20,
        juzFrom = 1,
        juzTo = 30;

  QuranQuestionsState copyWith({
    QuestionType? questionType,
    AyahsAnswersType? answersType,
    AyahsAnswerStates? ayahsAnswerStates,
    QuizAnswerStep? answerStep,
    bool? juzAnsweredCorrectly,
    Ayah? successQuestionAyah,
    List<QuranQuestionBottonModel>? buttonModels,
    String? errorMessage,
    bool? isLoading,
    bool? isPressed,
    int? quastionNumber,
    int? trueAnswersCounter,
    int? wrongAnwersCounter,
    int? selectedDropDownAnswerPage,
    int? selectedDropDownAnswerJuz,
    int? wrongPickedJuz,
    bool clearWrongPickedJuz = false,
    int? wrongPickedPage,
    bool clearWrongPickedPage = false,
    int? pageFrom,
    int? pageTo,
    int? juzFrom,
    int? juzTo,
  }) {
    return QuranQuestionsState(
      questionType: questionType ?? this.questionType,
      answersType: answersType ?? this.answersType,
      ayahsAnswerStates: ayahsAnswerStates ?? this.ayahsAnswerStates,
      answerStep: answerStep ?? this.answerStep,
      juzAnsweredCorrectly: juzAnsweredCorrectly ?? this.juzAnsweredCorrectly,
      successQuestionAyah: successQuestionAyah ?? this.successQuestionAyah,
      buttonModels: buttonModels ?? this.buttonModels,
      errorMessage: errorMessage ?? '',
      isLoading: isLoading ?? false,
      isPressed: isPressed ?? this.isPressed,
      quastionNumber: quastionNumber ?? this.quastionNumber,
      trueAnswersCounter: trueAnswersCounter ?? this.trueAnswersCounter,
      wrongAnwersCounter: wrongAnwersCounter ?? this.wrongAnwersCounter,
      selectedDropDownAnswerPage: selectedDropDownAnswerPage ?? this.selectedDropDownAnswerPage,
      selectedDropDownAnswerJuz: selectedDropDownAnswerJuz ?? this.selectedDropDownAnswerJuz,
      wrongPickedJuz: clearWrongPickedJuz ? null : (wrongPickedJuz ?? this.wrongPickedJuz),
      wrongPickedPage: clearWrongPickedPage ? null : (wrongPickedPage ?? this.wrongPickedPage),
      pageFrom: pageFrom ?? this.pageFrom,
      pageTo: pageTo ?? this.pageTo,
      juzFrom: juzFrom ?? this.juzFrom,
      juzTo: juzTo ?? this.juzTo,
    );
  }

  @override
  List<Object?> get props => [
        questionType,
        answersType,
        ayahsAnswerStates,
        answerStep,
        juzAnsweredCorrectly,
        successQuestionAyah,
        buttonModels,
        errorMessage,
        isLoading,
        isPressed,
        quastionNumber,
        trueAnswersCounter,
        wrongAnwersCounter,
        selectedDropDownAnswerPage,
        selectedDropDownAnswerJuz,
        wrongPickedJuz,
        wrongPickedPage,
        pageFrom,
        pageTo,
        juzFrom,
        juzTo,
      ];
}
