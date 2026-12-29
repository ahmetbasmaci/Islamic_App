import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/navigator_helper.dart';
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
        NavigatorHelper.pushNamed(AppRoutes.onboarding);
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
            child: Semantics(
              button: true,
              selected: selected,
              label: item.label,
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
            ),
          );
        }),
      ),
    );
  }
}
