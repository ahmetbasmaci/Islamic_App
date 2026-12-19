import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import '../../../../../core/utils/enums/enums.dart';
import '../../../quran_questions.dart';

class QuranQuestionsSettingsBottomSheetWidget extends StatelessWidget {
  const QuranQuestionsSettingsBottomSheetWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final primary = context.themeColors.primary;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        top: false,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
            builder: (context, state) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Icon(Icons.tune_rounded, color: primary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'إعدادات الاختبار',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const QuranQuestionSelectQuestionTypeWidget(),
                  const SizedBox(height: 14),
                  const QuranQuestionsSelectDifferentTestType(),
                  const SizedBox(height: 14),
                  const Row(
                    children: <Widget>[
                      Expanded(child: QuranQuestionsSelectFromOption(isPage: false)),
                      SizedBox(width: 10),
                      Expanded(child: QuranQuestionsSelectToOption(isPage: false)),
                    ],
                  ),
                  if (state.questionType == QuestionType.ayahInJuzAndPage) ...[
                    const SizedBox(height: 14),
                    const Row(
                      children: <Widget>[
                        Expanded(child: QuranQuestionsSelectFromOption(isPage: true)),
                        SizedBox(width: 10),
                        Expanded(child: QuranQuestionsSelectToOption(isPage: true)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 18),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.read<QuranQuestionsCubit>().getNextQuestion();
                    },
                    child: const Text('تطبيق وتحديث السؤال'),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
