import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/packages/location_detector/location_detector.dart';
import 'package:zad_almumin/core/services/notification_scheduler.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/features/pray_times/presentation/cubit/pray_times_cubit.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../widgets/next_prev_days_arrows.dart';
import '../widgets/offline_city_picker_sheet.dart';
import '../widgets/pray_time_left_card.dart';
import '../widgets/pray_times_info.dart';
import '../widgets/prayer_minute_offsets_sheet.dart';

class PrayTimesPage extends StatefulWidget {
  const PrayTimesPage({super.key});

  @override
  State<PrayTimesPage> createState() => _PrayTimesPageState();
}

class _PrayTimesPageState extends State<PrayTimesPage> with WidgetsBindingObserver {
  LocationPermissionStatus _locationStatus = const LocationPermissionStatus(
    serviceEnabled: true,
    permissionGranted: true,
    deniedForever: false,
  );
  NotificationPermissionStatus _notifStatus = const NotificationPermissionStatus(
    notificationsGranted: true,
    exactAlarmsGranted: true,
  );
  bool _promptedOnOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPermissions(autoPrompt: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions(autoPrompt: false, refreshIfGranted: true);
    }
  }

  Future<void> _checkPermissions({
    required bool autoPrompt,
    bool refreshIfGranted = false,
  }) async {
    if (!mounted) return;
    final cubit = context.read<PrayTimesCubit>();
    final prevLocReady = _locationStatus.isReady;

    var loc = await cubit.checkLocationPermission();
    var notif = await cubit.checkNotificationPermissions();
    if (!mounted) return;
    final hasManualCity = cubit.selectedManualCity != null;

    if (autoPrompt && !_promptedOnOpen && ((!hasManualCity && !loc.isReady) || !notif.allGranted)) {
      _promptedOnOpen = true;
      if (!hasManualCity && !loc.isReady && !loc.deniedForever && loc.serviceEnabled) {
        loc = await cubit.requestLocationPermission();
      }
      if (!notif.allGranted) {
        notif = await cubit.requestNotificationPermissions();
      }
      if (!mounted) return;
      if ((!hasManualCity && !loc.isReady) || !notif.allGranted) {
        await _showMissingPermissionsDialog(loc, notif);
      }
    }

    if (!mounted) return;
    setState(() {
      _locationStatus = loc;
      _notifStatus = notif;
    });

    if ((refreshIfGranted && loc.isReady && !prevLocReady) || (autoPrompt && loc.isReady)) {
      await cubit.updateTodayPrayerTimes(forceRefreshLocation: true);
    } else if (notif.notificationsGranted) {
      await cubit.resyncTodayPrayerAlarms();
    }
  }

  Future<void> _showMissingPermissionsDialog(
    LocationPermissionStatus loc,
    NotificationPermissionStatus notif,
  ) async {
    if (!mounted) return;
    final s = AppStrings.of(context);
    final reasons = <String>[];
    if (!loc.serviceEnabled) {
      reasons.add(s.prayerReasonGpsOff);
    } else if (!loc.permissionGranted) {
      reasons.add(s.prayerReasonLocationDenied);
    }
    if (!notif.notificationsGranted) {
      reasons.add(s.prayerReasonNotifDenied);
    } else if (!notif.exactAlarmsGranted) {
      reasons.add(s.prayerReasonExactAlarmDenied);
    }

    if (reasons.isEmpty) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(s.prayerPermissionsDialogTitle),
        content: Text(reasons.join('\n')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(s.prayerLater),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await _fixPermissions();
            },
            child: Text(s.prayerEnableNow),
          ),
        ],
      ),
    );
  }

  Future<void> _openCityPicker() async {
    final cubit = context.read<PrayTimesCubit>();
    final picked = await OfflineCityPickerSheet.show(
      context,
      currentCityId: cubit.selectedManualCity?.id,
    );
    if (picked == null || !mounted) return;
    final s = AppStrings.of(context);
    final locale = context.localeCode;
    if (picked.useGps) {
      await cubit.setManualCity(null);
      if (mounted) {
        ToatsHelper.show(s.prayerLocationGpsLabel);
      }
    } else if (picked.city != null) {
      await cubit.setManualCity(picked.city);
      if (mounted) {
        ToatsHelper.showSuccess(
          s.prayerLocationCitySetToast(picked.city!.localizedName(locale)),
        );
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _fixPermissions() async {
    final cubit = context.read<PrayTimesCubit>();
    if (!_locationStatus.isReady) {
      final loc = await cubit.requestLocationPermission();
      if (!mounted) return;
      setState(() => _locationStatus = loc);
      if (loc.isReady) {
        await cubit.updateTodayPrayerTimes(forceRefreshLocation: true);
      }
    }

    if (!_notifStatus.allGranted) {
      final before = _notifStatus;
      final after = await cubit.requestNotificationPermissions();
      if (!mounted) return;
      setState(() => _notifStatus = after);
      if (!after.allGranted &&
          before.notificationsGranted == after.notificationsGranted &&
          before.exactAlarmsGranted == after.exactAlarmsGranted) {
        await Geolocator.openAppSettings();
      } else if (after.notificationsGranted) {
        await cubit.resyncTodayPrayerAlarms();
      }
    }
  }

  Future<void> _showCalculationSettingsSheet(BuildContext context) async {
    final cubit = context.read<PrayTimesCubit>();
    var selectedMethod = cubit.selectedMethod;
    var selectedMadhab = cubit.selectedMadhab;
    final localOffsets = Map<PrayTimeType, int>.from(cubit.prayerMinuteOffsets);

    final s = AppStrings.of(context);
    final methodLabels = <CalculationMethod, String>{
      CalculationMethod.muslim_world_league: s.prayerMethodMwl,
      CalculationMethod.umm_al_qura: s.prayerMethodUmmAlQura,
      CalculationMethod.turkey: s.prayerMethodTurkey,
      CalculationMethod.egyptian: s.prayerMethodEgyptian,
      CalculationMethod.karachi: s.prayerMethodKarachi,
      CalculationMethod.north_america: s.prayerMethodNorthAmerica,
    };

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final primary = context.themeColors.primary;
            final sheetStrings = AppStrings.of(context);
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      sheetStrings.prayerCalcSettingsTitle,
                      textAlign: TextAlign.center,
                      style: context.theme.textTheme.titleMedium?.copyWith(color: primary),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      sheetStrings.prayerCalcLocationSectionLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: context.isDark ? 0.14 : 0.06),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: primary.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            cubit.selectedManualCity != null
                                ? Icons.location_city_rounded
                                : Icons.my_location_rounded,
                            size: 18,
                            color: primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              cubit.selectedManualCity != null
                                  ? cubit.selectedManualCity!.localizedName(context.localeCode)
                                  : sheetStrings.prayerLocationGpsLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              _openCityPicker();
                            },
                            child: Text(sheetStrings.prayerCalcChangeLocationAction),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      sheetStrings.prayerCalcMethodLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppModernDropdown<CalculationMethod>(
                      value: methodLabels.containsKey(selectedMethod)
                          ? selectedMethod
                          : CalculationMethod.muslim_world_league,
                      preferOpenUpward: true,
                      leadingIcon: Icons.public_rounded,
                      menuTitle: sheetStrings.prayerCalcMethodMenuTitle,
                      maxMenuHeight: context.height * 0.45,
                      items: methodLabels.entries
                          .map(
                            (e) => AppModernDropdownItem<CalculationMethod>(
                              value: e.key,
                              label: e.value,
                            ),
                          )
                          .toList(),
                      onChanged: (val) => setModalState(() => selectedMethod = val),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      sheetStrings.prayerMadhabLabel,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<Madhab>(
                      segments: [
                        ButtonSegment(
                          value: Madhab.shafi,
                          label: Text(sheetStrings.prayerMadhabShafi),
                        ),
                        ButtonSegment(
                          value: Madhab.hanafi,
                          label: Text(sheetStrings.prayerMadhabHanafi),
                        ),
                      ],
                      selected: {selectedMadhab},
                      onSelectionChanged: (set) {
                        if (set.isNotEmpty) setModalState(() => selectedMadhab = set.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    Text(
                      sheetStrings.prayerManualOffsetsTitle,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    PrayerMinuteOffsetsEditor(
                      offsets: localOffsets,
                      onChanged: (type, val) {
                        setModalState(() => localOffsets[type] = val);
                      },
                      onResetAll: () {
                        setModalState(() {
                          for (final key in localOffsets.keys.toList()) {
                            localOffsets[key] = 0;
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      onPressed: () async {
                        final toastMsg = sheetStrings.prayerUpdatedToast;
                        Navigator.of(sheetContext).pop();
                        await cubit.updateCalculationSettings(
                          method: selectedMethod,
                          madhab: selectedMadhab,
                          minuteOffsets: localOffsets,
                        );
                        ToatsHelper.show(toastMsg);
                      },
                      child: Text(sheetStrings.prayerSaveAndUpdateTimes),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final manualCity = context.read<PrayTimesCubit>().selectedManualCity;
    final hasMissingPermissions =
        (manualCity == null && !_locationStatus.isReady) || !_notifStatus.allGranted;
    final locale = context.localeCode;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return AppScaffold(
      title: s.prayTimes,
      usePadding: false,
      isRootTab: true,
      actions: [
        IconButton(
          tooltip: s.prayerQiblaCompass,
          icon: const Icon(Icons.explore_outlined),
          onPressed: () => NavigatorHelper.pushNamed(AppRoutes.qibla),
        ),
        IconButton(
          tooltip: s.prayerHijriCalendarTooltip,
          icon: const Icon(Icons.calendar_month_rounded),
          onPressed: () => NavigatorHelper.pushNamed(AppRoutes.hijriCalendar),
        ),
        IconButton(
          tooltip: s.prayerCalcMethodTooltip,
          icon: const Icon(Icons.tune_rounded),
          onPressed: () => _showCalculationSettingsSheet(context),
        ),
        BlocBuilder<PrayTimesCubit, PrayTimesState>(
          buildWhen: (prev, curr) => prev.isLoading != curr.isLoading,
          builder: (context, state) {
            return IconButton(
              tooltip: s.prayerRefreshTimesTooltip,
              onPressed: state.isLoading
                  ? null
                  : () => context
                      .read<PrayTimesCubit>()
                      .updateTodayPrayerTimes(forceRefreshLocation: true),
              icon: state.isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded),
            );
          },
        ),
      ],
      body: BlocConsumer<PrayTimesCubit, PrayTimesState>(
        listener: (context, state) {
          if (state.errorMessage.isNotEmpty) {
            final msg = state.errorMessage == PrayTimesCubit.fallbackMakkahErrorKey
                ? AppStrings.of(context).prayerLocationFallbackMakkah
                : state.errorMessage;
            ToatsHelper.showError(msg);
          }
        },
        builder: (context, state) {
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasMissingPermissions) ...[
                  _PrayPermissionBanner(
                    locationReady: manualCity != null || _locationStatus.isReady,
                    notifReady: _notifStatus.allGranted,
                    onTapFix: _fixPermissions,
                    onTapPickCity: _openCityPicker,
                  ),
                  const SizedBox(height: 12),
                ],
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _openCityPicker,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          manualCity != null
                              ? Icons.location_city_rounded
                              : Icons.my_location_rounded,
                          size: 18,
                          color: primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            manualCity != null
                                ? s.prayerLocationUsingManualCity(
                                    manualCity.localizedName(locale),
                                  )
                                : s.prayerLocationGpsLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: context.themeColors.onBackground,
                            ),
                          ),
                        ),
                        if (manualCity != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              s.prayerLocationManualModeBadge,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: primary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const AppFadeSlideIn(index: 0, child: PrayTimeLeftCard()),
                const SizedBox(height: 14),
                const AppFadeSlideIn(index: 1, child: NextPrevDaysArrows()),
                const SizedBox(height: 14),
                const AppFadeSlideIn(index: 2, child: PrayTimesInfo()),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PrayPermissionBanner extends StatelessWidget {
  const _PrayPermissionBanner({
    required this.locationReady,
    required this.notifReady,
    required this.onTapFix,
    required this.onTapPickCity,
  });

  final bool locationReady;
  final bool notifReady;
  final VoidCallback onTapFix;
  final VoidCallback onTapPickCity;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final warning = context.themeColors.warning;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final message = !locationReady && !notifReady
        ? s.prayerBannerBothMissing
        : !locationReady
            ? s.prayerBannerLocationMissing
            : s.prayerBannerNotifMissing;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: warning.withValues(alpha: 0.65), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.info_outline_rounded, color: warning, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: context.themeColors.onBackground.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              if (!locationReady)
                OutlinedButton.icon(
                  onPressed: onTapPickCity,
                  icon: const Icon(Icons.location_city_rounded, size: 16),
                  label: Text(s.prayerLocationSelectCityButton),
                ),
              TextButton(
                onPressed: onTapFix,
                child: Text(
                  s.prayerEnableAction,
                  style: TextStyle(fontWeight: FontWeight.w700, color: warning),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
