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
      title: 'مراجعة القرآن',
      usePadding: true,
      actions: const [QuranQuestionOptionsButton()],
      body: BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
        builder: (context, state) {
          if (state.isLoading) return const AppCircularProgressIndicator();

          final surface = AppThemes.cardSurface(context.theme.brightness);
          final border = AppThemes.hairlineBorder(context.theme.brightness);
          final primary = context.themeColors.primary;

          return Column(
            children: [
              const SizedBox(height: 12),
              AppFadeSlideIn(
                index: 0,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.psychology_alt_outlined, color: primary, size: 22),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'اختبر حفظك للقرآن واختر رقم الصفحة والجزء للآية',
                          style: context.theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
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
    );
  }
}
