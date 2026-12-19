import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/dart_extention.dart';
import 'package:zad_almumin/core/utils/resources/app_sizes.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/features/quran_questions/presentation/cubit/quran_questions_cubit.dart';

class QuranQuestionsQuestionCard extends StatelessWidget {
  const QuranQuestionsQuestionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final borderColor = context.themeColors.primary.withValues(alpha: 0.32);

    return Container(
      padding: EdgeInsets.all(AppSizes.cardPadding + 4),
      alignment: Alignment.center,
      constraints: BoxConstraints(minHeight: context.height * 0.2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: surface,
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.24 : 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: BlocBuilder<QuranQuestionsCubit, QuranQuestionsState>(
        builder: (context, state) {
          return SingleChildScrollView(
            child: Text(
              state.successQuestionAyah.text,
              textAlign: TextAlign.center,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: RiwayahCatalog.hafsFontFamily,
                fontSize: 22,
                height: 1.75,
                color: context.themeColors.onBackground,
              ),
            ),
          );
        },
      ),
    );
  }
}
