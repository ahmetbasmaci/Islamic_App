import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/enum_extentions.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import '../../../../../core/utils/enums/enums.dart';
import '../../../quran_questions.dart';

class QuranQuestionSelectQuestionTypeWidget extends StatelessWidget {
  const QuranQuestionSelectQuestionTypeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _title(context),
        const SizedBox(width: 12),
        SizedBox(
          width: 165,
          child: BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
            builder: (context, state) {
              return AppModernDropdown<AyahsAnswersType>(
                value: state.answersType,
                compact: true,
                minMenuWidth: 185,
                menuTitle: 'طريقة الإجابة',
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

  Text _title(BuildContext context) =>
      Text('اختر طريقة الإجابة:', style: AppStyles.bodyMediumBold(context));
}
