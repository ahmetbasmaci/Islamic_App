import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/features/pray_times/pray_times.dart';

class PrayTimeLeftCard extends StatelessWidget {
  const PrayTimeLeftCard({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return BlocBuilder<PrayTimesCubit, PrayTimesState>(
      builder: (context, state) {
        final isDark = context.isDark;
        final primary = context.themeColors.primary;
        final secondary = context.themeColors.secondary;
        final nextPrayer = context.read<PrayTimesCubit>().nextPrayModel.prayTimeType.translatedName;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 22),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: isDark
                  ? [const Color(0xFF1A2A22), const Color(0xFF121A16)]
                  : [primary, const Color(0xFF0E3E2C)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: secondary.withValues(alpha: 0.4), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                blurRadius: 14,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_active_outlined,
                      size: 15,
                      color: isDark ? secondary : const Color(0xFFF3DFA8),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      s.prayerNextPrayerBadge(nextPrayer),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              state.isLoading
                  ? const SizedBox(
                      height: 36,
                      width: 36,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      state.timeLeftToNextPrayTime.isEmpty ? '--:--:--' : state.timeLeftToNextPrayTime,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.6,
                        color: Colors.white,
                      ),
                    ),
              const SizedBox(height: 6),
              Text(
                s.prayerTimeRemainingLabel,
                style: TextStyle(
                  fontSize: 12.5,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
