import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';

import '../../../../../core/utils/enums/enums.dart';
import '../../../quran_questions.dart';

class QuranQuestionsSelectDifferentTestType extends StatelessWidget {
  const QuranQuestionsSelectDifferentTestType({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'نوع الاختبار:',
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
                menuTitle: 'نوع الاختبار',
                onChanged: (val) {
                  if (state.questionType != val) {
                    context.read<QuranQuestionsCubit>().changeQuestionType(val);
                  }
                },
                items: const [
                  AppModernDropdownItem(value: QuestionType.ayahInJuzAndPage, label: 'الآيات'),
                  AppModernDropdownItem(value: QuestionType.surahInJuz, label: 'السور'),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
