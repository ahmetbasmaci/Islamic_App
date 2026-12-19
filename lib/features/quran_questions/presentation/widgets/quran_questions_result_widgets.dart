import 'package:flutter/material.dart';
import '../../quran_questions.dart';

class QuranQuestionsResultWidgets extends StatelessWidget {
  const QuranQuestionsResultWidgets({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        QuranQuestionsQuestionCard(),
        SizedBox(height: 16),
        Expanded(
          child: SingleChildScrollView(
            physics: BouncingScrollPhysics(),
            child: QuestionAnswerOptions(),
          ),
        ),
        SizedBox(height: 12),
        QuestionsFooter(),
      ],
    );
  }
}
