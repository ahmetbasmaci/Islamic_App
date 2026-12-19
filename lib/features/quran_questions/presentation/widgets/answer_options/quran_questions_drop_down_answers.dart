import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';

import '../../../quran_questions.dart';

/// Free-choice 2-step selector (zero multiple-choice spoilers!):
///  - Step 1: User taps any Juz directly from a clean 1..30 grid (filtered by juzFrom..juzTo).
///  - Step 2: Once the Juz is confirmed correct, smoothly transitions to a clean 1..maxPage
///    Page grid for that exact Juz.
class QuranQuestionsDropDownAnswers extends StatelessWidget {
  const QuranQuestionsDropDownAnswers({super.key});

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final success = context.themeColors.success;
    final error = context.themeColors.error;
    final onBg = context.themeColors.onBackground;

    return BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
      builder: (context, state) {
        final cubit = context.read<QuranQuestionsCubit>();
        final s = AppStrings.of(context);
        final isAr = context.isArabicLang;
        final juzStr = isAr
            ? state.successQuestionAyah.juz.arabicNumber
            : '${state.successQuestionAyah.juz}';
        final showPageGrid = state.answerStep == QuizAnswerStep.selectPage ||
            (state.answerStep == QuizAnswerStep.completed && state.juzAnsweredCorrectly &&
                state.questionType == QuestionType.ayahInJuzAndPage);

        final int start;
        final int end;
        final String heading;
        if (showPageGrid) {
          final maxInJuz = QuranQuestionsCubit.maxPagesInJuz(state.successQuestionAyah.juz);
          start = state.pageFrom.clamp(1, maxInJuz);
          end = state.pageTo.clamp(start, maxInJuz);
          heading = s.quizSelectPageInJuz(juzStr);
        } else {
          start = state.juzFrom.clamp(1, 30);
          end = state.juzTo.clamp(start, 30);
          heading = s.quizSelectJuzNumber;
        }

        final numbers = List<int>.generate((end - start) + 1, (i) => start + i);
        final isCompleted = state.answerStep == QuizAnswerStep.completed;

        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.06),
                end: Offset.zero,
              ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
              child: child,
            ),
          ),
          child: Container(
            key: ValueKey('picker_${state.quastionNumber}_${showPageGrid ? 'page' : 'juz'}'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      showPageGrid ? Icons.auto_stories_rounded : Icons.layers_rounded,
                      size: 17,
                      color: primary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        heading,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: onBg,
                        ),
                      ),
                    ),
                    if (state.juzAnsweredCorrectly && showPageGrid)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: success.withValues(alpha: context.isDark ? 0.22 : 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.check_circle_rounded, size: 13, color: success),
                            const SizedBox(width: 4),
                            Text(
                              s.quizJuzNumber(juzStr),
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: success,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: showPageGrid ? 5 : 6,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: showPageGrid ? 1.25 : 1.12,
                  ),
                  itemCount: numbers.length,
                  itemBuilder: (context, idx) {
                    final value = numbers[idx];
                    final isCorrectTile = isCompleted &&
                        (showPageGrid
                            ? value == state.successQuestionAyah.page
                            : value == state.successQuestionAyah.juz);
                    final isWrongTile = isCompleted &&
                        (showPageGrid
                            ? value == state.wrongPickedPage
                            : value == state.wrongPickedJuz);

                    final Color bg;
                    final Color bd;
                    final Color fg;
                    if (isCorrectTile) {
                      bg = success;
                      bd = success;
                      fg = Colors.white;
                    } else if (isWrongTile) {
                      bg = error;
                      bd = error;
                      fg = Colors.white;
                    } else {
                      bg = primary.withValues(alpha: context.isDark ? 0.12 : 0.06);
                      bd = border;
                      fg = isCompleted ? onBg.withValues(alpha: 0.35) : onBg;
                    }

                    return InkWell(
                      borderRadius: BorderRadius.circular(11),
                      onTap: isCompleted
                          ? null
                          : () {
                              HapticFeedback.selectionClick();
                              if (showPageGrid) {
                                cubit.submitPageAnswer(value);
                              } else {
                                cubit.submitJuzAnswer(value);
                              }
                            },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: bd,
                            width: (isCorrectTile || isWrongTile) ? 1.6 : 1.0,
                          ),
                        ),
                        child: Text(
                          isAr ? value.arabicNumber : '$value',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: fg,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
