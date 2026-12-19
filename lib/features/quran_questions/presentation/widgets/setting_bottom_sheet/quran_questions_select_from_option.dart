import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';

import '../../../quran_questions.dart';

class QuranQuestionsSelectFromOption extends StatelessWidget {
  const QuranQuestionsSelectFromOption({super.key, required this.isPage});
  final bool isPage;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final label = isPage ? s.quizFromPage : s.quizFromJuz;
    return Row(
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 72,
          child: BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
            builder: (context, state) {
              return AppModernDropdown<int>(
                compact: true,
                minMenuWidth: 120,
                menuTitle: label,
                items: List.generate(
                  isPage ? 20 : 30,
                  (index) => AppModernDropdownItem(
                    value: index + 1,
                    label: '${index + 1}',
                  ),
                ),
                value: isPage ? state.pageFrom : state.juzFrom,
                onChanged: (val) {
                  if (isPage) {
                    context.read<QuranQuestionsCubit>().changePageFrom(val);
                  } else {
                    context.read<QuranQuestionsCubit>().changeJuzFrom(val);
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
