import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import '../../../quran_questions.dart';

class QuranQuestionQuestionInfoAndNextButton extends StatelessWidget {
  const QuranQuestionQuestionInfoAndNextButton({super.key});

  @override
  Widget build(BuildContext context) {
    final primary = context.themeColors.primary;
    final s = AppStrings.of(context);

    return BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
      buildWhen: (prev, curr) => prev.isPressed != curr.isPressed,
      builder: (context, state) {
        final answered = state.isPressed;
        return SizedBox(
          width: double.infinity,
          height: 50,
          child: answered
              ? ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    context.read<QuranQuestionsCubit>().getNextQuestion();
                  },
                  icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                  label: Text(
                    s.quizNextQuestion,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                  ),
                )
              : OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: primary,
                    side: BorderSide(color: primary.withValues(alpha: 0.38)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    context.read<QuranQuestionsCubit>().getNextQuestion();
                  },
                  icon: const Icon(Icons.refresh_rounded, size: 19),
                  label: Text(
                    s.quizChangeQuestion,
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                ),
        );
      },
    );
  }
}
