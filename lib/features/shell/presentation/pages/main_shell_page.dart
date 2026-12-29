import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/navigator_helper.dart';
import '../../../../core/services/device_power_helper.dart';
import '../../../../core/services/native_adhan_engine.dart';
import '../../../../core/services/prayer_bar_helper.dart';
import '../../../../core/utils/app_router.dart';
import '../../../../core/utils/resources/app_storage_keys.dart';
import '../../../../src/injection_container.dart';
import '../../../pray_times/presentation/cubit/pray_times_cubit.dart';
import '../../../quran/presentation/widgets/mini_audio_player_bar.dart';
import '../../../quran/quran.dart';

class MainShellPage extends StatefulWidget {
  const MainShellPage({
    super.key,
    required this.navigationShell,
  });

  static const double navBarHeight = 66.0;
  static const int quranTabIndex = 2;

  final StatefulNavigationShell navigationShell;

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  static bool _batteryDialogShownThisSession = false;
  static bool _onboardingShownThisSession = false;
  int _lastBranchIndex = MainShellPage.quranTabIndex;

  @override
  void initState() {
    super.initState();
    _lastBranchIndex = widget.navigationShell.currentIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.navigationShell.currentIndex == MainShellPage.quranTabIndex) {
        context.read<QuranCubit>().hideTopFooterPart();
      }
      unawaited(_bootstrapPrayerBarOnStartup());
      final onboardingDone = GetItManager.instance.localStorage
              .read<bool>(AppStorageKeys.onboardingV2Completed) ??
          false;
      if (!onboardingDone && !_onboardingShownThisSession) {
        _onboardingShownThisSession = true;
        _batteryDialogShownThisSession = true;
        NavigatorHelper.pushNamed(AppRoutes.onboarding);
      } else {
        unawaited(_checkBatteryOptimizationOnStartup());
      }
    });
  }

  @override
  void didUpdateWidget(covariant MainShellPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIndex = widget.navigationShell.currentIndex;
    if (newIndex != _lastBranchIndex) {
      _lastBranchIndex = newIndex;
      if (newIndex == MainShellPage.quranTabIndex) {
        context.read<QuranCubit>().hideTopFooterPart();
      }
    }
  }

  Future<void> _bootstrapPrayerBarOnStartup() async {
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    final prayCubit = context.read<PrayTimesCubit>();
    final current = prayCubit.state.currentDayPrayDetailesModel;
    if (current.fajrTimeModel.time.hour == 0 && current.fajrTimeModel.time.minute == 0) {
      await prayCubit.updateTodayPrayerTimes();
    } else {
      await PrayerBarHelper.syncPrayerBar(current);
    }
  }

  Future<void> _checkBatteryOptimizationOnStartup() async {
    if (_batteryDialogShownThisSession) return;
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    final notifStatus = await GetItManager.instance.alarmCubit.checkPermissions();
    final readiness = await DevicePowerHelper.evaluateAdhanReadiness(
      notificationsReady: notifStatus.allGranted,
    );
    if (!mounted || readiness.allCompleted || _batteryDialogShownThisSession) return;

    _batteryDialogShownThisSession = true;
    final primary = context.themeColors.primary;
    final success = context.themeColors.success;
    final warning = context.themeColors.warning;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final strings = AppStrings.of(dialogContext);
        final isAr = dialogContext.isArabicLang;
        final completedStr = isAr
            ? readiness.completedCount.arabicNumber
            : readiness.completedCount.toString();
        final totalStr = isAr
            ? readiness.totalCount.arabicNumber
            : readiness.totalCount.toString();

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          icon: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.notifications_active_rounded, color: primary, size: 28),
          ),
          title: Column(
            children: [
              Text(
                strings.appAdhanSetupTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: warning.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  strings.appAdhanSetupProgress(completedStr, totalStr),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: warning,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: readiness.completedCount / readiness.totalCount,
                  minHeight: 6,
                  backgroundColor: warning.withValues(alpha: 0.16),
                  valueColor: AlwaysStoppedAnimation<Color>(warning),
                ),
              ),
              const SizedBox(height: 12),
              _dialogStepRow(
                done: readiness.notificationsReady,
                label: strings.appAdhanStepNotifications,
                doneLabel: strings.done,
                pendingLabel: strings.appStatusMissing,
                doneColor: success,
                pendingColor: warning,
              ),
              const SizedBox(height: 6),
              _dialogStepRow(
                done: readiness.batteryExempt,
                label: strings.appAdhanStepBattery,
                doneLabel: strings.done,
                pendingLabel: strings.appStatusMissing,
                doneColor: success,
                pendingColor: warning,
              ),
              const SizedBox(height: 6),
              _dialogStepRow(
                done: readiness.autostartReady,
                label: strings.appAdhanStepAutostartXiaomi,
                doneLabel: strings.done,
                pendingLabel: strings.appStatusMissing,
                doneColor: success,
                pendingColor: warning,
              ),
              const SizedBox(height: 6),
              _dialogStepRow(
                done: readiness.dndAccessReady,
                label: strings.appAdhanStepDndAutoMute,
                doneLabel: strings.done,
                pendingLabel: strings.appStatusMissing,
                doneColor: success,
                pendingColor: warning,
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(strings.appLater),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                if (!readiness.batteryExempt) {
                  await DevicePowerHelper.requestIgnoreBatteryOptimizations();
                } else if (!readiness.dndAccessReady &&
                    readiness.notificationsReady &&
                    readiness.autostartReady) {
                  await NativeAdhanEngine.openDndAccessSettings();
                } else {
                  await NavigatorHelper.pushNamed(AppRoutes.alarm);
                }
              },
              icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
              label: Text(
                !readiness.batteryExempt
                    ? strings.appAdhanEnableBattery
                    : strings.appAdhanCompletePermissions,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _dialogStepRow({
    required bool done,
    required String label,
    required String doneLabel,
    required String pendingLabel,
    required Color doneColor,
    required Color pendingColor,
  }) {
    return Row(
      children: [
        Icon(
          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
          size: 18,
          color: done ? doneColor : pendingColor,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: done ? FontWeight.w500 : FontWeight.w700,
            ),
          ),
        ),
        Text(
          done ? doneLabel : pendingLabel,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: done ? doneColor : pendingColor,
          ),
        ),
      ],
    );
  }

  void _onSelectTab(BuildContext context, int index) {
    HapticFeedback.selectionClick();
    if (index == MainShellPage.quranTabIndex) {
      context.read<QuranCubit>().hideTopFooterPart();
    }
    _lastBranchIndex = index;
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = widget.navigationShell.currentIndex;
    final isQuranTab = currentIndex == MainShellPage.quranTabIndex;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return BlocBuilder<QuranCubit, QuranState>(
      buildWhen: (prev, curr) =>
          prev.showTopFooterPart != curr.showTopFooterPart ||
          prev.showTafseerPage != curr.showTafseerPage,
      builder: (context, quranState) {
        final showNavBar = !isQuranTab || quranState.showTopFooterPart;
        final isInPageTafseer = isQuranTab && quranState.showTafseerPage;

        return PopScope(
          canPop: isQuranTab && !isInPageTafseer,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (isInPageTafseer) {
              context.read<QuranCubit>().changeShowTafseerPage();
            } else if (!isQuranTab) {
              _onSelectTab(context, MainShellPage.quranTabIndex);
            }
          },
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: isQuranTab
                          ? 0
                          : (MainShellPage.navBarHeight + bottomInset),
                    ),
                    child: widget.navigationShell,
                  ),
                ),
                if (!isQuranTab)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: MainShellPage.navBarHeight + bottomInset,
                    child: const MiniQuranAudioBar(isQuranTab: false),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    ignoring: !showNavBar,
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      offset: showNavBar ? Offset.zero : const Offset(0, 1.15),
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: showNavBar ? 1.0 : 0.0,
                        child: _ModernBottomNavBar(
                          currentIndex: currentIndex,
                          bottomInset: bottomInset,
                          onTap: (index) => _onSelectTab(context, index),
                        ),
                      ),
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

class _ModernBottomNavBar extends StatelessWidget {
  const _ModernBottomNavBar({
    required this.currentIndex,
    required this.bottomInset,
    required this.onTap,
  });

  final int currentIndex;
  final double bottomInset;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final muted = context.themeColors.onBackground.withValues(alpha: 0.56);
    final strings = AppStrings.of(context);

    final items = [
      (
        label: strings.home,
        icon: Icons.auto_awesome_outlined,
        activeIcon: Icons.auto_awesome_rounded,
      ),
      (
        label: strings.muslimZikrs,
        icon: Icons.spa_outlined,
        activeIcon: Icons.spa_rounded,
      ),
      (
        label: strings.quran,
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
      ),
      (
        label: strings.prayTimes,
        icon: Icons.access_time_outlined,
        activeIcon: Icons.access_time_filled_rounded,
      ),
      (
        label: strings.appMore,
        icon: Icons.grid_view_outlined,
        activeIcon: Icons.grid_view_rounded,
      ),
    ];

    return Container(
      height: MainShellPage.navBarHeight + bottomInset,
      padding: EdgeInsets.only(bottom: bottomInset, left: 6, right: 6, top: 6),
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: border, width: 1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.06),
            blurRadius: 14,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: List.generate(items.length, (index) {
          final item = items[index];
          final selected = index == currentIndex;

          return Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => onTap(index),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: EdgeInsets.symmetric(
                      horizontal: selected ? 14 : 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? primary.withValues(alpha: isDark ? 0.22 : 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      selected ? item.activeIcon : item.icon,
                      size: 22,
                      color: selected ? primary : muted,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected ? primary : muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
