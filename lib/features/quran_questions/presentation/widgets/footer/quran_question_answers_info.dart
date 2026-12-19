import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import '../../../../../core/utils/resources/resources.dart';
import '../../../quran_questions.dart';

class QuranQuestionAnswersInfo extends StatelessWidget {
  const QuranQuestionAnswersInfo({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        correctAndWrongAnswersLabels2(context: context, isCorrect: true),
        correctAndWrongAnswersLabels2(context: context, isCorrect: false),
      ],
    );
  }

  Widget correctAndWrongAnswersLabels2({required BuildContext context, required bool isCorrect}) {
    final s = AppStrings.of(context);
    return SizedBox(
      width: context.width * .45,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            isCorrect ? s.quizCorrectAnswersLabel : s.quizWrongAnswersLabel,
            style: AppStyles.bodyMediumBold(context).copyWith(
              color: isCorrect ? context.themeColors.success : context.themeColors.error,
            ),
          ),
          BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
            builder: (context, state) {
              return Text(
                isCorrect
                    ? '${context.read<QuranQuestionsCubit>().state.trueAnswersCounter}'
                    : '${context.read<QuranQuestionsCubit>().state.wrongAnwersCounter}',
                style: AppStyles.bodyMediumBold(context).copyWith(
                  color: isCorrect ? context.themeColors.success : context.themeColors.error,
                ),
              );
            },
          )
        ],
      ),
    );
  }
}
