import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../quran/quran.dart';

class MainShellPage extends StatelessWidget {
  const MainShellPage({
    super.key,
    required this.navigationShell,
  });

  static const double navBarHeight = 66.0;

  final StatefulNavigationShell navigationShell;

  void _onSelectTab(BuildContext context, int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;
    final isQuranTab = currentIndex == 0;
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
              _onSelectTab(context, 0);
            }
          },
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.only(
                      bottom: isQuranTab ? 0 : (navBarHeight + bottomInset),
                    ),
                    child: navigationShell,
                  ),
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
        label: strings.quran,
        icon: Icons.menu_book_outlined,
        activeIcon: Icons.menu_book_rounded,
      ),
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
        label: strings.prayTimes,
        icon: Icons.access_time_outlined,
        activeIcon: Icons.access_time_filled_rounded,
      ),
      (
        label: Localizations.localeOf(context).languageCode == 'ar' ? 'المزيد' : 'More',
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
