import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';
import 'package:zad_almumin/core/widget/progress_indicator/app_circular_progress_indicator.dart';
import '../../quran_questions.dart';
import '../widgets/mutashabihat_quiz_view.dart';

class QuranQuestionsPage extends StatefulWidget {
  const QuranQuestionsPage({super.key});

  @override
  State<QuranQuestionsPage> createState() => _QuranQuestionsPageState();
}

class _QuranQuestionsPageState extends State<QuranQuestionsPage> {
  int _activeTab = 0; // 0 = Verse Locations, 1 = Mutashabihat Quiz

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;

    return AppScaffold(
      title: s.quizTitle,
      usePadding: false,
      actions: _activeTab == 0 ? const [QuranQuestionOptionsButton()] : null,
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                ),
                child: Row(
                  children: [
                    _tabPill(
                      label: s.quizTabPositions,
                      selected: _activeTab == 0,
                      primary: primary,
                      onBg: onBg,
                      onTap: () => setState(() => _activeTab = 0),
                    ),
                    _tabPill(
                      label: s.quizTabMutashabihat,
                      selected: _activeTab == 1,
                      primary: primary,
                      onBg: onBg,
                      onTap: () => setState(() => _activeTab = 1),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _activeTab == 1
                    ? const MutashabihatQuizView()
                    : BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
                        builder: (context, state) {
                          if (state.isLoading ||
                              state.successQuestionAyah.text.isEmpty) {
                            return const Center(
                              child: AppCircularProgressIndicator(),
                            );
                          }

                          return Column(
                            children: [
                              AppFadeSlideIn(
                                index: 0,
                                child: _ScoreDashboardBar(state: state),
                              ),
                              const SizedBox(height: 10),
                              _QuizModeQuickToggle(state: state),
                              const SizedBox(height: 10),
                              const Expanded(
                                child: AppFadeSlideIn(
                                  index: 1,
                                  child: QuranQuestionsResultWidgets(),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabPill({
    required String label,
    required bool selected,
    required Color primary,
    required Color onBg,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? primary : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? Colors.white : onBg.withValues(alpha: 0.72),
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreDashboardBar extends StatelessWidget {
  const _ScoreDashboardBar({required this.state});

  final QuranQuestionsState state;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final success = context.themeColors.success;
    final error = context.themeColors.error;
    final totalAnswered = state.trueAnswersCounter + state.wrongAnwersCounter;
    final accuracy = totalAnswered > 0
        ? ((state.trueAnswersCounter / totalAnswered) * 100).round()
        : null;

    final s = AppStrings.of(context);
    final isAr = context.isArabicLang;
    String formatNumber(int n) => isAr ? n.arabicNumber : '$n';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: WrapAlignment.spaceBetween,
        children: [
          _statPill(
            context: context,
            icon: Icons.quiz_outlined,
            label: s.quizQuestionLabel,
            value: formatNumber(state.quastionNumber),
            color: primary,
          ),
          _statPill(
            context: context,
            icon: Icons.check_circle_rounded,
            label: s.quizCorrectLabel,
            value: formatNumber(state.trueAnswersCounter),
            color: success,
          ),
          _statPill(
            context: context,
            icon: Icons.cancel_rounded,
            label: s.quizWrongLabel,
            value: formatNumber(state.wrongAnwersCounter),
            color: error,
          ),
          if (accuracy != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                s.quizAccuracyPercent(formatNumber(accuracy)),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _statPill({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: context.isDark ? 0.16 : 0.09),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 4),
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: 0.85),
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
            child: Text(
              value,
              key: ValueKey('$label-$value'),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuizModeQuickToggle extends StatelessWidget {
  const _QuizModeQuickToggle({required this.state});

  final QuranQuestionsState state;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;
    final s = AppStrings.of(context);
    final isFreeMode = state.answersType == AyahsAnswersType.dropDownMenu;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          _pill(
            label: s.quizModeFree,
            selected: isFreeMode,
            primary: primary,
            onBg: onBg,
            onTap: () {
              if (!isFreeMode) {
                HapticFeedback.selectionClick();
                context
                    .read<QuranQuestionsCubit>()
                    .changeAnswerType(AyahsAnswersType.dropDownMenu);
              }
            },
          ),
          _pill(
            label: s.quizModeFourChoices,
            selected: !isFreeMode,
            primary: primary,
            onBg: onBg,
            onTap: () {
              if (isFreeMode) {
                HapticFeedback.selectionClick();
                context
                    .read<QuranQuestionsCubit>()
                    .changeAnswerType(AyahsAnswersType.buttons);
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _pill({
    required String label,
    required bool selected,
    required Color primary,
    required Color onBg,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: selected ? primary : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : onBg.withValues(alpha: 0.72),
            ),
          ),
        ),
      ),
    );
  }
}
