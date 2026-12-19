import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/features/pray_times/pray_times.dart';

import '../../../../core/utils/resources/resources.dart';
import '../../../../core/widget/progress_indicator/app_circular_progress_indicator.dart';

class PrayTimeLeftCard extends StatelessWidget {
  const PrayTimeLeftCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PrayTimesCubit, PrayTimesState>(
      builder: (context, state) {
        final primary = context.themeColors.primary;
        final surface = AppThemes.cardSurface(context.theme.brightness);
        final border = AppThemes.hairlineBorder(context.theme.brightness);

        return Container(
          margin: EdgeInsets.only(top: AppSizes.spaceBetweanParts, bottom: 12),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          width: context.width * 0.72,
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: primary.withValues(alpha: 0.35), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: context.isDark ? 0.24 : 0.05),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                context.read<PrayTimesCubit>().nextPrayModel.prayTimeType.translatedName,
                style: AppStyles.titleMedium(context).copyWith(color: primary),
              ),
              Divider(height: 20, color: border),
              state.isLoading
                  ? const AppCircularProgressIndicator()
                  : Text(
                      state.timeLeftToNextPrayTime,
                      textAlign: TextAlign.center,
                      style: AppStyles.titleLarge(context).copyWith(
                        fontSize: 28,
                        letterSpacing: 1.2,
                      ),
                    ),
            ],
          ),
        );
      },
    );
  }
}
