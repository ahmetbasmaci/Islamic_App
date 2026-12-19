import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';
import 'package:zad_almumin/core/widget/progress_indicator/app_circular_progress_indicator.dart';
import '../../quran_questions.dart';

class QuranQuestionsPage extends StatelessWidget {
  const QuranQuestionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'اختبار القرآن',
      usePadding: false,
      actions: const [QuranQuestionOptionsButton()],
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          top: false,
          child: BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
            builder: (context, state) {
              if (state.isLoading || state.successQuestionAyah.text.isEmpty) {
                return const Center(child: AppCircularProgressIndicator());
              }

              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                child: Column(
                  children: [
                    AppFadeSlideIn(
                      index: 0,
                      child: _ScoreDashboardBar(state: state),
                    ),
                    const SizedBox(height: 14),
                    const Expanded(
                      child: AppFadeSlideIn(
                        index: 1,
                        child: QuranQuestionsResultWidgets(),
                      ),
                    ),
                  ],
                ),
              );
            },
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
            label: 'السؤال',
            value: state.quastionNumber.arabicNumber,
            color: primary,
          ),
          _statPill(
            context: context,
            icon: Icons.check_circle_rounded,
            label: 'صحيح',
            value: state.trueAnswersCounter.arabicNumber,
            color: success,
          ),
          _statPill(
            context: context,
            icon: Icons.cancel_rounded,
            label: 'خطأ',
            value: state.wrongAnwersCounter.arabicNumber,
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
                '${accuracy.arabicNumber}٪',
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
