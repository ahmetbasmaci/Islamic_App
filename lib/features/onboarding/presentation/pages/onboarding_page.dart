import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/services/device_power_helper.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';
import 'package:zad_almumin/features/khatmah/presentation/cubit/khatmah_cubit.dart';
import 'package:zad_almumin/features/pray_times/presentation/cubit/pray_times_cubit.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/src/injection_container.dart';

/// UI/UX Pro Max redesigned 3-step onboarding experience:
/// - Calm Swiss-minimalist RTL hierarchy with 8dp rhythm & >=48dp touch targets
/// - Balanced 2x2 Riwayah cards with native KFGQPC sample words & Imam grouping
/// - Live Pair Hero Strip with one-tap Swap (⇄) and progressive-disclosure info modal (ⓘ)
/// - Equal 3-column high-contrast compare selector
/// - Full user freedom: Skip, Back, and Next controls across every step
/// - Adaptive max-width reading measure (520dp) for small phones, large phones, and iPads
class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _step = 0;

  QiraahRiwayah _activeRiwayah = QiraahRiwayah.hafsAsim;
  QiraahRiwayah _compareRiwayah = QiraahRiwayah.shubahAsim;
  bool _permissionsRequested = false;
  int? _selectedDailyPages = 20; // Default 30-day Khatmah

  @override
  void initState() {
    super.initState();
    final qState = context.read<MushafQiraatCubit>().state;
    _activeRiwayah = qState.activeRiwayah;
    _compareRiwayah = qState.compareRiwayah;
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  static String _sampleWordFor(QiraahRiwayah riwayah) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
        return 'مَٰلِكِ';
      case QiraahRiwayah.shubahAsim:
        return 'هُزُؤٗا';
      case QiraahRiwayah.warshNafi:
        return 'يُومِنُونَ';
      case QiraahRiwayah.qalunNafi:
        return 'مَلِكِ';
    }
  }

  Future<void> _requestPrayerPermissions() async {
    HapticFeedback.lightImpact();
    try {
      await Geolocator.requestPermission();
    } catch (_) {}
    try {
      await GetItManager.instance.alarmCubit.requestPermissions();
    } catch (_) {}
    if (!kIsWeb && Platform.isAndroid) {
      try {
        await DevicePowerHelper.requestIgnoreBatteryOptimizations();
      } catch (_) {}
    }
    if (mounted) {
      setState(() => _permissionsRequested = true);
      context.read<PrayTimesCubit>().updateTodayPrayerTimes();
    }
  }

  Future<void> _finish({bool applySelections = true}) async {
    if (applySelections) {
      final qiraatCubit = context.read<MushafQiraatCubit>();
      await qiraatCubit.selectRiwayahPair(_activeRiwayah, _compareRiwayah);
      if (mounted) {
        context.read<QuranReaderCubit>().syncForRiwayah(_activeRiwayah);
      }
      if (_selectedDailyPages != null && mounted) {
        await context
            .read<KhatmahCubit>()
            .startPlan(dailyPages: _selectedDailyPages!, startPage: 1);
      }
    }
    await GetItManager.instance.localStorage
        .write(AppStorageKeys.onboardingV2Completed, true);
    if (mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _nextStep() {
    HapticFeedback.selectionClick();
    if (_step < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish(applySelections: true);
    }
  }

  void _prevStep() {
    if (_step <= 0) return;
    HapticFeedback.selectionClick();
    _pageController.previousPage(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  void _swapPair() {
    HapticFeedback.mediumImpact();
    setState(() {
      final prevActive = _activeRiwayah;
      _activeRiwayah = _compareRiwayah;
      _compareRiwayah = prevActive;
    });
  }

  void _showSystemInfoDialog(BuildContext context) {
    final s = AppStrings.of(context);
    final primary = context.themeColors.primary;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.school_outlined, color: primary, size: 26),
        ),
        title: Text(
          s.riwayahSystemInfoTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
        content: Text(
          s.riwayahSystemInfoBody,
          style: const TextStyle(fontSize: 13.5, height: 1.65),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              s.done,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final locale = context.localeCode;
    final brightness = context.theme.brightness;
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final surface = AppThemes.cardSurface(brightness);
    final hairline = AppThemes.hairlineBorder(brightness);
    final diffAccent = isDark ? const Color(0xFFE08B8B) : const Color(0xFF9E2A2B);
    final bg = isDark ? const Color(0xFF0E1411) : const Color(0xFFFAF6EE);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                // Top Progress & Skip Bar
                SizedBox(
                  height: 56,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Row(
                          children: List.generate(3, (i) {
                            final active = i == _step;
                            final completed = i < _step;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              margin: const EdgeInsetsDirectional.only(end: 6),
                              width: active ? 28 : 8,
                              height: 7,
                              decoration: BoxDecoration(
                                color: active
                                    ? primary
                                    : (completed
                                        ? primary.withValues(alpha: 0.55)
                                        : primary.withValues(alpha: 0.2)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${(_step + 1).localizedNumber(locale)} / ${3.localizedNumber(locale)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: context.themeColors.onBackground.withValues(alpha: 0.56),
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: () => _finish(applySelections: false),
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          child: Text(
                            s.onboardingSkip,
                            style: TextStyle(
                              fontSize: 13.5,
                              color: primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Steps Content
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (i) => setState(() => _step = i),
                    children: [
                      _buildRiwayahStep(
                        s: s,
                        primary: primary,
                        diffAccent: diffAccent,
                        surface: surface,
                        hairline: hairline,
                        isDark: isDark,
                      ),
                      _buildPermissionsStep(
                        s: s,
                        primary: primary,
                        secondary: secondary,
                        surface: surface,
                        hairline: hairline,
                        isDark: isDark,
                      ),
                      _buildKhatmahStep(
                        s: s,
                        primary: primary,
                        secondary: secondary,
                        surface: surface,
                        hairline: hairline,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),

                // Sticky Bottom Action Footer (Back + Primary CTA)
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                  decoration: BoxDecoration(
                    color: bg,
                    border: Border(top: BorderSide(color: hairline)),
                  ),
                  child: Row(
                    children: [
                      if (_step > 0) ...[
                        OutlinedButton.icon(
                          onPressed: _prevStep,
                          icon: const Icon(Icons.arrow_back_rounded, size: 19),
                          label: Text(
                            s.prev,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 52),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            foregroundColor: context.themeColors.onBackground,
                            side: BorderSide(color: hairline, width: 1.2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: _nextStep,
                          icon: Icon(
                            _step == 2
                                ? Icons.menu_book_rounded
                                : Icons.arrow_forward_rounded,
                            size: 20,
                          ),
                          label: Text(
                            _step == 2 ? s.onboardingStartNow : s.onboardingNext,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(double.infinity, 52),
                            backgroundColor: primary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRiwayahStep({
    required AppStrings s,
    required Color primary,
    required Color diffAccent,
    required Color surface,
    required Color hairline,
    required bool isDark,
  }) {
    final activeProfile = RiwayahCatalog.byType(_activeRiwayah);
    final compareProfile = RiwayahCatalog.byType(_compareRiwayah);
    final onBg = context.themeColors.onBackground;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Compact Brand Header
          Center(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: primary.withValues(alpha: isDark ? 0.28 : 0.16),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset(
                  'assets/images/icons/app_logo.png',
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Icon(Icons.menu_book_rounded, size: 48, color: primary),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            s.onboardingStep1Title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: onBg,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.onboardingStep1Subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: onBg.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 16),

          // Live Pair Hero Strip Card (replaces verbose gray text wall)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: hairline),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _pairBadge(
                    label: activeProfile.localizedShortLabel(s),
                    color: primary,
                    isDark: isDark,
                  ),
                ),
                IconButton(
                  tooltip: s.riwayahSwapTooltip,
                  onPressed: _swapPair,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    backgroundColor: primary.withValues(alpha: isDark ? 0.16 : 0.08),
                  ),
                  icon: Icon(Icons.swap_horiz_rounded, color: primary, size: 22),
                ),
                Expanded(
                  child: _pairBadge(
                    label: compareProfile.localizedShortLabel(s),
                    color: diffAccent,
                    isDark: isDark,
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: s.riwayahSystemInfoTitle,
                  onPressed: () => _showSystemInfoDialog(context),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(44, 44),
                  ),
                  icon: Icon(
                    Icons.info_outline_rounded,
                    color: onBg.withValues(alpha: 0.65),
                    size: 21,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Primary Riwayah — Balanced 2x2 Grid grouped by Imam
          Text(
            s.riwayahPickerActiveLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: primary,
            ),
          ),
          const SizedBox(height: 8),
          _imamGroupHeader(s.quranImamAsim, s.quranKufiCounting, onBg),
          const SizedBox(height: 6),
          Row(
            children: RiwayahCatalog.forImam(QiraahImam.asim).map((p) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _OnboardingRiwayahCard(
                    profile: p,
                    sampleWord: _sampleWordFor(p.riwayah),
                    selected: _activeRiwayah == p.riwayah,
                    accent: primary,
                    surface: surface,
                    hairline: hairline,
                    isDark: isDark,
                    onTap: () => _selectPrimaryRiwayah(p),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          _imamGroupHeader(s.qiraatImamNafi, s.quranMadaniCounting, onBg),
          const SizedBox(height: 6),
          Row(
            children: RiwayahCatalog.forImam(QiraahImam.nafi).map((p) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: _OnboardingRiwayahCard(
                    profile: p,
                    sampleWord: _sampleWordFor(p.riwayah),
                    selected: _activeRiwayah == p.riwayah,
                    accent: primary,
                    surface: surface,
                    hairline: hairline,
                    isDark: isDark,
                    onTap: () => _selectPrimaryRiwayah(p),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),

          // Compare Riwayah — Balanced 3-Equal-Column High-Contrast Row
          Text(
            s.riwayahPickerCompareLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: diffAccent,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: RiwayahCatalog.all
                .where((p) => p.riwayah != _activeRiwayah)
                .map((p) {
              final selected = _compareRiwayah == p.riwayah;
              final sameImam = RiwayahCatalog.isSameImamPair(_activeRiwayah, p.riwayah);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Material(
                    color: selected
                        ? diffAccent.withValues(alpha: isDark ? 0.24 : 0.11)
                        : surface,
                    borderRadius: BorderRadius.circular(13),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(13),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _compareRiwayah = p.riwayah);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        constraints: const BoxConstraints(minHeight: 54),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(13),
                          border: Border.all(
                            color: selected ? diffAccent : hairline,
                            width: selected ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (selected) ...[
                                  Icon(
                                    Icons.check_circle_rounded,
                                    size: 14,
                                    color: diffAccent,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Flexible(
                                  child: Text(
                                    p.localizedShortLabel(s),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: selected ? diffAccent : onBg,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              sameImam
                                  ? s.riwayahPairSameImamBadge
                                  : s.riwayahPairCrossImamBadge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? diffAccent.withValues(alpha: 0.9)
                                    : onBg.withValues(alpha: 0.6),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  void _selectPrimaryRiwayah(RiwayahProfile p) {
    HapticFeedback.selectionClick();
    setState(() {
      _activeRiwayah = p.riwayah;
      if (_compareRiwayah == p.riwayah) {
        _compareRiwayah = p.counterpart;
      }
    });
  }

  Widget _pairBadge({
    required String label,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 40),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.1),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  Widget _imamGroupHeader(String imamName, String counting, Color onBg) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Text(
            imamName,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: onBg.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              counting,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: onBg.withValues(alpha: 0.52),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionsStep({
    required AppStrings s,
    required Color primary,
    required Color secondary,
    required Color surface,
    required Color hairline,
    required bool isDark,
  }) {
    final onBg = context.themeColors.onBackground;
    final success = context.themeColors.success;

    final benefits = <(IconData, Color, String)>[
      (Icons.cloud_off_rounded, primary, s.onboardingBenefitOfflineAdhan),
      if (!kIsWeb && Platform.isAndroid)
        (Icons.volume_off_rounded, secondary, s.onboardingBenefitAutoMute),
      (Icons.vibration_rounded, primary, s.onboardingBenefitShakeSilence),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: primary.withValues(alpha: isDark ? 0.14 : 0.08),
              ),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: primary.withValues(alpha: isDark ? 0.24 : 0.14),
                ),
                child: Icon(Icons.notifications_active_rounded, size: 32, color: primary),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            s.onboardingStep2Title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: onBg,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.onboardingStep2Subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: onBg.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 24),

          // Single grouped benefits card with hairline dividers
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: hairline),
            ),
            child: Column(
              children: List.generate(benefits.length, (i) {
                final b = benefits[i];
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: b.$2.withValues(alpha: isDark ? 0.2 : 0.11),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(b.$1, color: b.$2, size: 21),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              b.$3,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                                color: onBg,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (i < benefits.length - 1)
                      Divider(height: 1, indent: 66, endIndent: 14, color: hairline),
                  ],
                );
              }),
            ),
          ),
          const SizedBox(height: 24),

          // Full-width 52dp permission action button
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            decoration: BoxDecoration(
              color: _permissionsRequested
                  ? success.withValues(alpha: isDark ? 0.2 : 0.1)
                  : primary.withValues(alpha: isDark ? 0.14 : 0.07),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _permissionsRequested
                    ? success.withValues(alpha: 0.6)
                    : primary.withValues(alpha: 0.45),
                width: 1.2,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: _requestPrayerPermissions,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 52),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _permissionsRequested
                            ? Icons.check_circle_rounded
                            : Icons.security_rounded,
                        color: _permissionsRequested ? success : primary,
                        size: 21,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _permissionsRequested
                              ? s.onboardingPermissionsDone
                              : s.onboardingEnablePermissions,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: _permissionsRequested ? success : primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKhatmahStep({
    required AppStrings s,
    required Color primary,
    required Color secondary,
    required Color surface,
    required Color hairline,
    required bool isDark,
  }) {
    final onBg = context.themeColors.onBackground;
    final options = <(String, int?, IconData, Color)>[
      (s.khatmahPreset30Days, 20, Icons.local_fire_department_rounded, primary),
      (s.khatmahPreset60Days, 10, Icons.calendar_month_rounded, secondary),
      (s.khatmahPreset4Pages, 4, Icons.menu_book_rounded, primary),
      (s.khatmahPreset2Pages, 2, Icons.bookmark_added_rounded, secondary),
      (s.onboardingKhatmahLater, null, Icons.schedule_rounded, onBg),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 84,
              height: 84,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: secondary.withValues(alpha: isDark ? 0.14 : 0.09),
              ),
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: secondary.withValues(alpha: isDark ? 0.24 : 0.16),
                ),
                child: Icon(Icons.auto_stories_rounded, size: 32, color: secondary),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            s.onboardingStep3Title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: onBg,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            s.onboardingStep3Subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: onBg.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 20),
          ...options.map((opt) {
            final selected = _selectedDailyPages == opt.$2;
            final badgeColor = opt.$4;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: selected
                    ? primary.withValues(alpha: isDark ? 0.22 : 0.1)
                    : surface,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedDailyPages = opt.$2);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    constraints: const BoxConstraints(minHeight: 56),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? primary : hairline,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: (selected ? primary : badgeColor)
                                .withValues(alpha: isDark ? 0.22 : 0.11),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            opt.$3,
                            size: 20,
                            color: selected
                                ? primary
                                : badgeColor.withValues(alpha: opt.$2 == null ? 0.65 : 1.0),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            opt.$1,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                              color: onBg,
                            ),
                          ),
                        ),
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.radio_button_unchecked_rounded,
                          color: selected ? primary : onBg.withValues(alpha: 0.35),
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _OnboardingRiwayahCard extends StatelessWidget {
  const _OnboardingRiwayahCard({
    required this.profile,
    required this.sampleWord,
    required this.selected,
    required this.accent,
    required this.surface,
    required this.hairline,
    required this.isDark,
    required this.onTap,
  });

  final RiwayahProfile profile;
  final String sampleWord;
  final bool selected;
  final Color accent;
  final Color surface;
  final Color hairline;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final onBg = context.themeColors.onBackground;

    return Material(
      color: selected ? accent.withValues(alpha: isDark ? 0.24 : 0.1) : surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          constraints: const BoxConstraints(minHeight: 74),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? accent : hairline,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      profile.localizedShortLabel(s),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: selected ? accent : onBg,
                      ),
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check_circle_rounded, size: 17, color: accent),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                sampleWord,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: profile.fontFamily,
                  fontSize: 18,
                  height: 1.35,
                  color: onBg.withValues(alpha: selected ? 0.96 : 0.78),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
