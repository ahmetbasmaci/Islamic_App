import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';

import '../../../../../core/utils/enums/enums.dart';
import '../../../quran_questions.dart';

class QuranQuestionsSelectDifferentTestType extends StatelessWidget {
  const QuranQuestionsSelectDifferentTestType({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            s.quizTestTypeColon,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 150,
          child: BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
            builder: (context, state) {
              return AppModernDropdown<QuestionType>(
                value: state.questionType,
                compact: true,
                minMenuWidth: 165,
                menuTitle: s.quizTestType,
                onChanged: (val) {
                  if (state.questionType != val) {
                    context.read<QuranQuestionsCubit>().changeQuestionType(val);
                  }
                },
                items: [
                  AppModernDropdownItem(value: QuestionType.ayahInJuzAndPage, label: s.ayahs),
                  AppModernDropdownItem(value: QuestionType.surahInJuz, label: s.surahs),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
