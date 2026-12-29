import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';
import 'package:zad_almumin/features/quran/quran.dart';

import '../../domain/entities/khatmah_plan.dart';
import '../cubit/khatmah_cubit.dart';

class KhatmahPage extends StatefulWidget {
  const KhatmahPage({super.key});

  @override
  State<KhatmahPage> createState() => _KhatmahPageState();
}

class _KhatmahPageState extends State<KhatmahPage> {
  int _selectedStartPage = 1;
  int _customDailyPages = 4;

  @override
  void initState() {
    super.initState();
    final plan = context.read<KhatmahCubit>().state.plan;
    _selectedStartPage = plan.isActive ? plan.nextPageToRead : 1;
    _customDailyPages = plan.dailyPages.clamp(1, 40);
  }

  String _num(BuildContext context, int n) =>
      context.isArabicLang ? n.arabicNumber : '$n';

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final cardColor = AppThemes.cardSurface(context.theme.brightness);
    final borderColor = AppThemes.hairlineBorder(context.theme.brightness);

    return AppScaffold(
      title: s.khatmahPageTitle,
      usePadding: false,
      showSettingsBtn: false,
      body: BlocConsumer<KhatmahCubit, KhatmahState>(
        listener: (context, state) {
          if (state.justCompletedFullKhatmah) {
            ToatsHelper.showSuccess(s.khatmahFullCompletedToast);
            context.read<KhatmahCubit>().acknowledgeCelebration();
          } else if (state.justCompletedDailyWird) {
            ToatsHelper.showSuccess(s.khatmahDailyCompletedToast);
            context.read<KhatmahCubit>().acknowledgeCelebration();
          }
        },
        builder: (context, state) {
          final plan = state.plan;
          final now = DateTime.now();
          final pct = (plan.progressPercent * 100).round();
          final streak = plan.effectiveStreak(now);
          final remToday = plan.todayRemainingPages(now);
          final finish = plan.estimatedFinishDate(now);
          final finishStr = '${finish.year}-${finish.month.toString().padLeft(2, '0')}-${finish.day.toString().padLeft(2, '0')}';

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              if (plan.isActive) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: AppThemes.heroGradient(context.theme.brightness, primary),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Text(
                            s.khatmahProgressPercent(_num(context, pct)),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              remToday == 0
                                  ? s.khatmahTodayDoneBadge
                                  : s.khatmahRemainingToday(_num(context, remToday)),
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: plan.progressPercent,
                          minHeight: 10,
                          backgroundColor: Colors.white.withValues(alpha: 0.2),
                          valueColor: AlwaysStoppedAnimation<Color>(secondary),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                context
                                    .read<QuranCubit>()
                                    .goToPage(plan.nextPageToRead - 1);
                                NavigatorHelper.pushReplacementNamed(AppRoutes.quran);
                              },
                              icon: const Icon(Icons.menu_book_rounded, size: 18),
                              label: Text(
                                s.khatmahContinueFromPage(
                                  _num(context, plan.nextPageToRead),
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: primary,
                                padding: const EdgeInsets.symmetric(vertical: 11),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          if (remToday > 0) ...[
                            const SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                HapticFeedback.mediumImpact();
                                context.read<KhatmahCubit>().completeTodayWird();
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: secondary,
                                foregroundColor: const Color(0xFF1A1E1B),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                s.khatmahMarkTodayDone,
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.05,
                  children: [
                    _statTile(
                      cardColor,
                      borderColor,
                      Icons.local_fire_department_rounded,
                      secondary,
                      s.khatmahStatStreak,
                      s.khatmahStreakDays(_num(context, streak)),
                    ),
                    _statTile(
                      cardColor,
                      borderColor,
                      Icons.today_rounded,
                      primary,
                      s.khatmahStatDailyGoal,
                      s.khatmahPagesPerDay(_num(context, plan.dailyPages)),
                    ),
                    _statTile(
                      cardColor,
                      borderColor,
                      Icons.workspace_premium_rounded,
                      secondary,
                      s.khatmahStatCompleted,
                      _num(context, plan.completedKhatmahs),
                    ),
                    _statTile(
                      cardColor,
                      borderColor,
                      Icons.event_available_rounded,
                      primary,
                      s.khatmahStatExpectedFinish,
                      finishStr,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
              ],
              Text(
                s.khatmahChoosePresetTitle,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: primary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _presetChip(
                    context,
                    label: s.khatmahPreset15Days,
                    onTap: () => context
                        .read<KhatmahCubit>()
                        .startPlanByDays(targetDays: 15, startPage: _selectedStartPage),
                  ),
                  _presetChip(
                    context,
                    label: s.khatmahPreset30Days,
                    onTap: () => context
                        .read<KhatmahCubit>()
                        .startPlanByDays(targetDays: 30, startPage: _selectedStartPage),
                  ),
                  _presetChip(
                    context,
                    label: s.khatmahPreset60Days,
                    onTap: () => context
                        .read<KhatmahCubit>()
                        .startPlanByDays(targetDays: 60, startPage: _selectedStartPage),
                  ),
                  _presetChip(
                    context,
                    label: s.khatmahPreset4Pages,
                    onTap: () => context
                        .read<KhatmahCubit>()
                        .startPlan(dailyPages: 4, startPage: _selectedStartPage),
                  ),
                  _presetChip(
                    context,
                    label: s.khatmahPreset2Pages,
                    onTap: () => context
                        .read<KhatmahCubit>()
                        .startPlan(dailyPages: 2, startPage: _selectedStartPage),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      s.khatmahCustomPlanTitle,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.khatmahPagesPerDay(_num(context, _customDailyPages)),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.remove_circle_outline),
                          onPressed: _customDailyPages > 1
                              ? () => setState(() => _customDailyPages--)
                              : null,
                        ),
                        IconButton(
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: _customDailyPages < 40
                              ? () => setState(() => _customDailyPages++)
                              : null,
                        ),
                      ],
                    ),
                    Slider(
                      value: _selectedStartPage.toDouble(),
                      min: 1,
                      max: KhatmahPlan.totalMushafPages.toDouble(),
                      divisions: 120,
                      label: _num(context, _selectedStartPage),
                      activeColor: primary,
                      onChanged: (v) => setState(() => _selectedStartPage = v.round()),
                    ),
                    Text(
                      s.khatmahStartPageLabel(_num(context, _selectedStartPage)),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.themeColors.onBackground.withValues(alpha: 0.72),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: () {
                        HapticFeedback.lightImpact();
                        context.read<KhatmahCubit>().startPlan(
                              dailyPages: _customDailyPages,
                              startPage: _selectedStartPage,
                            );
                        ToatsHelper.showSuccess(s.khatmahPlanStartedToast);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        plan.isActive
                            ? s.khatmahUpdatePlanButton
                            : s.khatmahStartPlanButton,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
              ),
              if (plan.isActive) ...[
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor),
                  ),
                  child: SwitchListTile(
                    value: plan.autoTrackReading,
                    onChanged: (val) =>
                        context.read<KhatmahCubit>().setAutoTrackReading(val),
                    secondary: Icon(Icons.auto_mode_rounded, color: primary),
                    title: Text(
                      s.khatmahAutoTrackTitle,
                      style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      s.khatmahAutoTrackSubtitle,
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            context.read<KhatmahCubit>().resetCurrentKhatmah(),
                        icon: const Icon(Icons.restart_alt_rounded, size: 18),
                        label: Text(s.khatmahResetButton),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => context.read<KhatmahCubit>().clearPlan(),
                        icon: const Icon(Icons.pause_circle_outline_rounded, size: 18),
                        label: Text(s.khatmahPauseButton),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _statTile(
    Color bg,
    Color border,
    IconData icon,
    Color accent,
    String label,
    String value,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: accent, size: 19),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10.8, color: Colors.grey),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _presetChip(
    BuildContext context, {
    required String label,
    required VoidCallback onTap,
  }) {
    final primary = context.themeColors.primary;
    return ActionChip(
      avatar: Icon(Icons.bolt_rounded, size: 16, color: primary),
      label: Text(
        label,
        style: const TextStyle(fontSize: 12.2, fontWeight: FontWeight.w700),
      ),
      onPressed: () {
        HapticFeedback.selectionClick();
        onTap();
        ToatsHelper.showSuccess(AppStrings.of(context).khatmahPlanStartedToast);
      },
    );
  }
}
