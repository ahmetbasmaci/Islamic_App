import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import '../../../../../core/utils/enums/enums.dart';
import '../../../quran_questions.dart';

class QuranQuestionsButtonAnswerItem extends StatefulWidget {
  final QuranQuestionBottonModel quranQuestionButtonModel;
  const QuranQuestionsButtonAnswerItem({
    super.key,
    required this.quranQuestionButtonModel,
  });

  @override
  State<QuranQuestionsButtonAnswerItem> createState() =>
      _QuranQuestionsButtonAnswerItemState();
}

class _QuranQuestionsButtonAnswerItemState extends State<QuranQuestionsButtonAnswerItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
  }

  @override
  void didUpdateWidget(covariant QuranQuestionsButtonAnswerItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldModel = oldWidget.quranQuestionButtonModel;
    final newModel = widget.quranQuestionButtonModel;
    if (oldModel.runtimeType != newModel.runtimeType &&
        (newModel is QuranQuestionCurrectBottonModel ||
            newModel is QuranQuestionWrongBottonModel)) {
      _animController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<QuranQuestionsCubit>();
    final state = cubit.state;
    final s = AppStrings.of(context);
    final isAr = context.isArabicLang;
    final model = widget.quranQuestionButtonModel;
    final juzStr = isAr ? model.juz.arabicNumber : '${model.juz}';
    final pageStr = isAr ? model.page.arabicNumber : '${model.page}';
    final isCorrect = model is QuranQuestionCurrectBottonModel;
    final isWrong = model is QuranQuestionWrongBottonModel;
    final isMuted = state.isPressed && !isCorrect && !isWrong;

    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final success = context.themeColors.success;
    final error = context.themeColors.error;
    final onBg = context.themeColors.onBackground;

    final Color bgColor;
    final Color borderColor;
    final Color textColor;
    if (isCorrect) {
      bgColor = success.withValues(alpha: context.isDark ? 0.24 : 0.14);
      borderColor = success;
      textColor = success;
    } else if (isWrong) {
      bgColor = error.withValues(alpha: context.isDark ? 0.24 : 0.13);
      borderColor = error;
      textColor = error;
    } else {
      bgColor = surface;
      borderColor = border;
      textColor = onBg;
    }

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        double dx = 0;
        double scale = 1.0;
        if (isWrong && _animController.isAnimating) {
          dx = math.sin(_animController.value * math.pi * 5) *
              (1 - _animController.value) *
              7;
        } else if (isCorrect && _animController.isAnimating) {
          scale = 1.0 + math.sin(_animController.value * math.pi) * 0.06;
        }
        return Transform.translate(
          offset: Offset(dx, 0),
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 220),
        opacity: isMuted ? 0.45 : 1.0,
        child: AppPressableScale(
          borderRadius: BorderRadius.circular(16),
          onTap: state.isPressed
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  cubit.buttonAnswerPressed(model);
                },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor,
                width: (isCorrect || isWrong) ? 1.8 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: (isCorrect ? success : (isWrong ? error : Colors.black))
                      .withValues(alpha: context.isDark ? 0.2 : 0.05),
                  blurRadius: (isCorrect || isWrong) ? 12 : 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (state.answerStep == QuizAnswerStep.selectPage ||
                          (state.answerStep == QuizAnswerStep.completed &&
                              state.juzAnsweredCorrectly &&
                              state.questionType == QuestionType.ayahInJuzAndPage)) ...[
                        Text(
                          s.quizPageNumber(pageStr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: isCorrect || isWrong ? textColor : primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.quizInJuz(juzStr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: textColor.withValues(alpha: 0.72),
                          ),
                        ),
                      ] else
                        Text(
                          s.quizJuzNumber(juzStr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: isCorrect || isWrong ? textColor : primary,
                          ),
                        ),
                    ],
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: isCorrect
                      ? Icon(
                          Icons.check_circle_rounded,
                          key: const ValueKey('correct_icon'),
                          color: success,
                          size: 24,
                        )
                      : isWrong
                          ? Icon(
                              Icons.cancel_rounded,
                              key: const ValueKey('wrong_icon'),
                              color: error,
                              size: 24,
                            )
                          : Icon(
                              Icons.radio_button_unchecked_rounded,
                              key: const ValueKey('idle_icon'),
                              color: onBg.withValues(alpha: 0.25),
                              size: 20,
                            ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
