import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/enum_extentions.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import '../../../../../core/utils/enums/enums.dart';
import '../../../quran_questions.dart';

class QuranQuestionSelectQuestionTypeWidget extends StatelessWidget {
  const QuranQuestionSelectQuestionTypeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Row(
      children: [
        Expanded(child: _title(context, s)),
        const SizedBox(width: 10),
        SizedBox(
          width: 160,
          child: BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
            builder: (context, state) {
              return AppModernDropdown<AyahsAnswersType>(
                value: state.answersType,
                compact: true,
                minMenuWidth: 185,
                menuTitle: s.quizAnswerMethod,
                onChanged: (val) => context.read<QuranQuestionsCubit>().changeAnswerType(val),
                items: AyahsAnswersType.values
                    .map(
                      (e) => AppModernDropdownItem<AyahsAnswersType>(
                        value: e,
                        label: e.translatedName,
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ),
      ],
    );
  }

  Text _title(BuildContext context, AppStrings s) => Text(
        s.quizChooseAnswerMethod,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppStyles.bodyMediumBold(context),
      );
}
