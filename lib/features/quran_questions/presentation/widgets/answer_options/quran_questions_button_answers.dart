import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../quran_questions.dart';

class QuranQuestionsButtonAnswers extends StatelessWidget {
  const QuranQuestionsButtonAnswers({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
      builder: (context, state) {
        final models = state.buttonModels;
        if (models.isEmpty) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
          );
        }
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.95,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: models.length,
          itemBuilder: (context, index) {
            return QuranQuestionsButtonAnswerItem(
              key: ValueKey('opt_${state.quastionNumber}_$index'),
              quranQuestionButtonModel: models[index],
            );
          },
        );
      },
    );
  }
}
