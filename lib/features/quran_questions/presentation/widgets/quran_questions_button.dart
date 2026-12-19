import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../quran_questions.dart';

class QuestionAnswerOptions extends StatelessWidget {
  const QuestionAnswerOptions({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
        builder: (context, state) {
          return state.answersType == AyahsAnswersType.dropDownMenu
              ? const QuranQuestionsDropDownAnswers()
              : const QuranQuestionsButtonAnswers();
        },
      ),
    );
  }
}
