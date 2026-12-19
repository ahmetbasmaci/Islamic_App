import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';

import '../../../quran_questions.dart';

class QuranQuestionsSelectToOption extends StatelessWidget {
  const QuranQuestionsSelectToOption({super.key, required this.isPage});
  final bool isPage;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final label = isPage ? s.quizToPage : s.quizToJuz;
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
              final start = isPage ? state.pageFrom : state.juzFrom;
              final count = isPage ? (21 - state.pageFrom) : (31 - state.juzFrom);
              return AppModernDropdown<int>(
                compact: true,
                minMenuWidth: 120,
                menuTitle: label,
                value: isPage ? state.pageTo : state.juzTo,
                onChanged: (val) {
                  if (isPage) {
                    context.read<QuranQuestionsCubit>().changePageTo(val);
                  } else {
                    context.read<QuranQuestionsCubit>().changeJuzTo(val);
                  }
                },
                items: List.generate(
                  count > 0 ? count : 1,
                  (index) => AppModernDropdownItem(
                    value: start + index,
                    label: '${start + index}',
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
