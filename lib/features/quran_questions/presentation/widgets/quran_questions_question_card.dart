import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/features/quran_questions/presentation/cubit/quran_questions_cubit.dart';

class QuranQuestionsQuestionCard extends StatefulWidget {
  const QuranQuestionsQuestionCard({super.key});

  @override
  State<QuranQuestionsQuestionCard> createState() => _QuranQuestionsQuestionCardState();
}

class _QuranQuestionsQuestionCardState extends State<QuranQuestionsQuestionCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _feedbackController;

  List<String> _praiseMessages(AppStrings s) => [
        s.quizPraise1,
        s.quizPraise2,
        s.quizPraise3,
        s.quizPraise4,
      ];

  @override
  void initState() {
    super.initState();
    _feedbackController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _feedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final primary = context.themeColors.primary;
    final success = context.themeColors.success;
    final error = context.themeColors.error;

    return BlocConsumer<QuranQuestionsCubit, QuranQuestionsState>(
      listenWhen: (prev, curr) => prev.ayahsAnswerStates != curr.ayahsAnswerStates,
      listener: (context, state) {
        if (state.ayahsAnswerStates == AyahsAnswerStates.currect) {
          HapticFeedback.lightImpact();
          _feedbackController.forward(from: 0);
        } else if (state.ayahsAnswerStates == AyahsAnswerStates.wrong) {
          HapticFeedback.heavyImpact();
          _feedbackController.forward(from: 0);
        } else {
          _feedbackController.reset();
        }
      },
      builder: (context, state) {
        final answerState = state.ayahsAnswerStates;
        final isCorrect = answerState == AyahsAnswerStates.currect;
        final isWrong = answerState == AyahsAnswerStates.wrong;
        final isStep2 = state.answerStep == QuizAnswerStep.selectPage;
        final accentColor = isCorrect
            ? success
            : (isWrong ? error : (isStep2 ? success : primary));

        final s = AppStrings.of(context);
        final isAr = context.isArabicLang;
        final juzStr = isAr
            ? state.successQuestionAyah.juz.arabicNumber
            : '${state.successQuestionAyah.juz}';
        final pageStr = isAr
            ? state.successQuestionAyah.page.arabicNumber
            : '${state.successQuestionAyah.page}';
        final praiseList = _praiseMessages(s);

        final String promptText;
        if (state.questionType == QuestionType.surahInJuz) {
          promptText = s.quizPromptSelectJuzForAyah;
        } else if (state.answerStep == QuizAnswerStep.selectJuz) {
          promptText = s.quizStep1SelectJuz;
        } else if (state.answerStep == QuizAnswerStep.selectPage) {
          promptText = s.quizStep2SelectPage(juzStr);
        } else {
          promptText = isCorrect ? s.quizAnswerCompletedCorrect : s.quizQuestionResult;
        }

        return AnimatedBuilder(
          animation: _feedbackController,
          builder: (context, child) {
            double dx = 0;
            double scale = 1.0;
            if (isWrong && _feedbackController.isAnimating) {
              dx = math.sin(_feedbackController.value * math.pi * 5) *
                  (1 - _feedbackController.value) *
                  9;
            } else if (isCorrect && _feedbackController.isAnimating) {
              scale = 1.0 + math.sin(_feedbackController.value * math.pi) * 0.025;
            }
            return Transform.translate(
              offset: Offset(dx, 0),
              child: Transform.scale(scale: scale, child: child),
            );
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: surface,
              border: Border.all(
                color: accentColor.withValues(alpha: answerState == AyahsAnswerStates.none ? 0.25 : 0.72),
                width: answerState == AyahsAnswerStates.none ? 1.1 : 1.7,
              ),
              boxShadow: [
                BoxShadow(
                  color: (answerState == AyahsAnswerStates.none ? Colors.black : accentColor)
                      .withValues(alpha: context.isDark ? 0.24 : 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              (isCorrect || isStep2)
                                  ? Icons.verified_rounded
                                  : (isWrong ? Icons.info_outline_rounded : Icons.auto_awesome_rounded),
                              size: 15,
                              color: accentColor,
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                promptText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: accentColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: context.height * 0.14,
                    maxHeight: context.height * 0.24,
                  ),
                  child: Center(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 280),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.08),
                              end: Offset.zero,
                            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic)),
                            child: child,
                          ),
                        ),
                        child: Text(
                          state.successQuestionAyah.text.trim(),
                          key: ValueKey('q_${state.quastionNumber}_${state.successQuestionAyah.text}'),
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontFamily: RiwayahCatalog.hafsFontFamily,
                            fontSize: 23,
                            height: 1.8,
                            color: context.themeColors.onBackground,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  child: answerState == AyahsAnswerStates.none
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: _AnswerFeedbackBanner(
                            isCorrect: isCorrect,
                            message: isCorrect
                                ? praiseList[state.trueAnswersCounter % praiseList.length]
                                : (state.questionType == QuestionType.ayahInJuzAndPage
                                    ? s.quizCorrectAnswerJuzAndPage(juzStr, pageStr)
                                    : s.quizCorrectAnswerJuzOnly(juzStr)),
                            surahInfo: state.successQuestionAyah.surahName.isNotEmpty
                                ? state.successQuestionAyah.surahName.removeTashkil.trim()
                                : null,
                            accent: accentColor,
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AnswerFeedbackBanner extends StatelessWidget {
  const _AnswerFeedbackBanner({
    required this.isCorrect,
    required this.message,
    required this.accent,
    this.surahInfo,
  });

  final bool isCorrect;
  final String message;
  final Color accent;
  final String? surahInfo;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: context.isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            isCorrect ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            color: accent,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
                if (surahInfo != null && surahInfo!.isNotEmpty)
                  Text(
                    surahInfo!,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: context.themeColors.onBackground.withValues(alpha: 0.68),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
