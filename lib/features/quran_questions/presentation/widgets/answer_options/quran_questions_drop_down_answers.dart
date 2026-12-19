import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';

import '../../../../../core/utils/enums/enums.dart';
import '../../../quran_questions.dart';

class QuranQuestionsDropDownAnswers extends StatelessWidget {
  const QuranQuestionsDropDownAnswers({super.key});

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final success = context.themeColors.success;
    final error = context.themeColors.error;

    return BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
      builder: (context, state) {
        final cubit = context.read<QuranQuestionsCubit>();
        final showPagePicker = state.questionType == QuestionType.ayahInJuzAndPage;
        final juzOptions = _buildRange(state.juzFrom, state.juzTo);
        final pageOptions = _buildRange(state.pageFrom, state.pageTo);

        final selectedJuz = juzOptions.contains(state.selectedDropDownAnswerJuz)
            ? state.selectedDropDownAnswerJuz
            : juzOptions.first;
        final selectedPage = pageOptions.contains(state.selectedDropDownAnswerPage)
            ? state.selectedDropDownAnswerPage
            : pageOptions.first;

        final Color confirmBg;
        if (state.ayahsAnswerStates == AyahsAnswerStates.currect) {
          confirmBg = success;
        } else if (state.ayahsAnswerStates == AyahsAnswerStates.wrong) {
          confirmBg = error;
        } else {
          confirmBg = primary;
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _selectOptionRow(
                context: context,
                title: 'اختر الجزء',
                correctValue: state.successQuestionAyah.juz,
                selectedValue: selectedJuz,
                showCorrectHint: state.ayahsAnswerStates == AyahsAnswerStates.wrong,
                disabled: state.isPressed,
                options: juzOptions,
                itemLabelBuilder: (v) => 'الجزء ${v.arabicNumber}',
                onChanged: cubit.updateSelectedDropDownAnswerJuz,
              ),
              if (showPagePicker) ...[
                const SizedBox(height: 12),
                _selectOptionRow(
                  context: context,
                  title: 'اختر الصفحة في الجزء',
                  correctValue: state.successQuestionAyah.page,
                  selectedValue: selectedPage,
                  showCorrectHint: state.ayahsAnswerStates == AyahsAnswerStates.wrong,
                  disabled: state.isPressed,
                  options: pageOptions,
                  itemLabelBuilder: (v) => 'صفحة ${v.arabicNumber}',
                  onChanged: cubit.updateSelectedDropDownAnswerPage,
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: state.isPressed
                      ? null
                      : () {
                          HapticFeedback.lightImpact();
                          cubit.dropDownAnswerPressed();
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: confirmBg,
                    disabledBackgroundColor: confirmBg.withValues(alpha: 0.72),
                    foregroundColor: Colors.white,
                    disabledForegroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(
                    state.ayahsAnswerStates == AyahsAnswerStates.currect
                        ? Icons.check_circle_rounded
                        : (state.ayahsAnswerStates == AyahsAnswerStates.wrong
                            ? Icons.cancel_rounded
                            : Icons.check_rounded),
                    size: 20,
                  ),
                  label: Text(
                    state.ayahsAnswerStates == AyahsAnswerStates.currect
                        ? 'إجابة صحيحة'
                        : (state.ayahsAnswerStates == AyahsAnswerStates.wrong
                            ? 'إجابة غير صحيحة'
                            : 'تأكيد الإجابة'),
                    style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _selectOptionRow({
    required BuildContext context,
    required String title,
    required int correctValue,
    required int selectedValue,
    required bool showCorrectHint,
    required bool disabled,
    required List<int> options,
    required String Function(int) itemLabelBuilder,
    required ValueChanged<int> onChanged,
  }) {
    final success = context.themeColors.success;
    final onBg = context.themeColors.onBackground;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: onBg,
                ),
              ),
              if (showCorrectHint)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'الصحيح: ${itemLabelBuilder(correctValue)}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: success,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 132,
          child: AppModernDropdown<int>(
            value: selectedValue,
            compact: true,
            minMenuWidth: 150,
            menuTitle: title,
            onChanged: disabled ? null : onChanged,
            items: options
                .map(
                  (v) => AppModernDropdownItem<int>(
                    value: v,
                    label: itemLabelBuilder(v),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }

  List<int> _buildRange(int start, int end) {
    final s = start <= end ? start : end;
    final e = end >= start ? end : start;
    return List<int>.generate((e - s) + 1, (i) => s + i);
  }
}
