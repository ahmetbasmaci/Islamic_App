import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/services/device_power_helper.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';
import 'package:zad_almumin/features/khatmah/presentation/cubit/khatmah_cubit.dart';
import 'package:zad_almumin/features/pray_times/presentation/cubit/pray_times_cubit.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/src/injection_container.dart';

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
    if (_step < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish(applySelections: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final bg = isDark ? const Color(0xFF0E1411) : const Color(0xFFFAF6EE);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Row(
                    children: List.generate(3, (i) {
                      final active = i == _step;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        margin: const EdgeInsetsDirectional.only(end: 6),
                        width: active ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active ? primary : primary.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => _finish(applySelections: false),
                    child: Text(
                      s.onboardingSkip,
                      style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _step = i),
                children: [
                  _buildRiwayahStep(s, primary, secondary, isDark),
                  _buildPermissionsStep(s, primary, secondary, isDark),
                  _buildKhatmahStep(s, primary, secondary, isDark),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _nextStep,
                  icon: Icon(
                    _step == 2
                        ? Icons.menu_book_rounded
                        : Icons.arrow_forward_rounded,
                    size: 20,
                  ),
                  label: Text(
                    _step == 2 ? s.onboardingStartNow : s.onboardingNext,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRiwayahStep(
    AppStrings s,
    Color primary,
    Color secondary,
    bool isDark,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Image.asset(
              'assets/images/icons/app_logo.png',
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Icon(Icons.menu_book_rounded, size: 54, color: primary),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.onboardingStep1Title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            s.onboardingStep1Subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: context.themeColors.onBackground.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: RiwayahCatalog.all.map((p) {
              final selected = _activeRiwayah == p.riwayah;
              return ChoiceChip(
                selected: selected,
                selectedColor: primary,
                checkmarkColor: Colors.white,
                label: Text(
                  p.localizedName(s),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? Colors.white
                        : context.themeColors.onBackground,
                  ),
                ),
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _activeRiwayah = p.riwayah;
                    if (_compareRiwayah == p.riwayah) {
                      _compareRiwayah = p.counterpart;
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          Text(
            s.riwayahPickerCompareLabel,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: secondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: RiwayahCatalog.all
                .where((p) => p.riwayah != _activeRiwayah)
                .map((p) {
              final selected = _compareRiwayah == p.riwayah;
              return ChoiceChip(
                selected: selected,
                selectedColor: secondary.withValues(alpha: 0.2),
                label: Text(
                  p.localizedShortLabel(s),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onSelected: (_) => setState(() => _compareRiwayah = p.riwayah),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: isDark ? 0.16 : 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: primary.withValues(alpha: 0.22)),
            ),
            child: Text(
              s.riwayahSystemInfoBody,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.2, height: 1.55),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionsStep(
    AppStrings s,
    Color primary,
    Color secondary,
    bool isDark,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.notifications_active_rounded, size: 42, color: primary),
          ),
          const SizedBox(height: 16),
          Text(
            s.onboardingStep2Title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            s.onboardingStep2Subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: context.themeColors.onBackground.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 20),
          _benefitRow(Icons.cloud_off_rounded, primary, s.onboardingBenefitOfflineAdhan),
          const SizedBox(height: 10),
          if (!kIsWeb && Platform.isAndroid) ...[
            _benefitRow(Icons.volume_off_rounded, secondary, s.onboardingBenefitAutoMute),
            const SizedBox(height: 10),
          ],
          _benefitRow(Icons.vibration_rounded, primary, s.onboardingBenefitShakeSilence),
          const SizedBox(height: 22),
          OutlinedButton.icon(
            onPressed: _requestPrayerPermissions,
            icon: Icon(
              _permissionsRequested
                  ? Icons.check_circle_rounded
                  : Icons.security_rounded,
              color: _permissionsRequested ? context.themeColors.success : primary,
            ),
            label: Text(
              _permissionsRequested
                  ? s.onboardingPermissionsDone
                  : s.onboardingEnablePermissions,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _benefitRow(IconData icon, Color accent, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: accent, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKhatmahStep(
    AppStrings s,
    Color primary,
    Color secondary,
    bool isDark,
  ) {
    final options = <(String, int?)>[
      (s.khatmahPreset30Days, 20),
      (s.khatmahPreset60Days, 10),
      (s.khatmahPreset4Pages, 4),
      (s.khatmahPreset2Pages, 2),
      (s.onboardingKhatmahLater, null),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        children: [
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: secondary.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.auto_stories_rounded, size: 42, color: secondary),
          ),
          const SizedBox(height: 16),
          Text(
            s.onboardingStep3Title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            s.onboardingStep3Subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: context.themeColors.onBackground.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 18),
          ...options.map((opt) {
            final selected = _selectedDailyPages == opt.$2;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedDailyPages = opt.$2);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  decoration: BoxDecoration(
                    color: selected
                        ? primary.withValues(alpha: isDark ? 0.24 : 0.12)
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.04)
                            : Colors.white),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? primary
                          : context.theme.dividerColor.withValues(alpha: 0.45),
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: selected ? primary : Colors.grey,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          opt.$1,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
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
