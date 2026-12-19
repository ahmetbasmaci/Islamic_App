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

    if (autoPrompt && !_promptedOnOpen && (!loc.isReady || !notif.allGranted)) {
      _promptedOnOpen = true;
      if (!loc.isReady && !loc.deniedForever && loc.serviceEnabled) {
        loc = await cubit.requestLocationPermission();
      }
      if (!notif.allGranted) {
        notif = await cubit.requestNotificationPermissions();
      }
      if (!mounted) return;
      if (!loc.isReady || !notif.allGranted) {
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
    final reasons = <String>[];
    if (!loc.serviceEnabled) {
      reasons.add('• خدمة الموقع (GPS) مغلقة لحساب مواقيت مدينتك بدقة.');
    } else if (!loc.permissionGranted) {
      reasons.add('• صلاحية الموقع مرفوضة لحساب مواقيت الصلاة لمنطقتك.');
    }
    if (!notif.notificationsGranted) {
      reasons.add('• صلاحية الإشعارات مرفوضة ولن يعمل صوت الأذان بدونها.');
    } else if (!notif.exactAlarmsGranted) {
      reasons.add('• صلاحية المنبهات الدقيقة مطلوبة ليعمل الأذان في وقته.');
    }

    if (reasons.isEmpty) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('صلاحيات مطلوبة لمواقيت الصلاة والأذان'),
        content: Text(reasons.join('\n')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('لاحقاً'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await _fixPermissions();
            },
            child: const Text('تفعيل الآن'),
          ),
        ],
      ),
    );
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

    const methodLabels = <CalculationMethod, String>{
      CalculationMethod.muslim_world_league: 'رابطة العالم الإسلامي',
      CalculationMethod.umm_al_qura: 'أم القرى (مكة المكرمة)',
      CalculationMethod.turkey: 'رئاسة الشؤون الدينية التركية (ديانت)',
      CalculationMethod.egyptian: 'الهيئة المصرية العامة للمساحة',
      CalculationMethod.karachi: 'جامعة العلوم الإسلامية (كراتشي)',
      CalculationMethod.north_america: 'أمريكا الشمالية (ISNA)',
    };

    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final primary = context.themeColors.primary;
            return Directionality(
              textDirection: TextDirection.rtl,
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'إعدادات حساب المواقيت',
                        textAlign: TextAlign.center,
                        style: context.theme.textTheme.titleMedium?.copyWith(color: primary),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'طريقة الحساب',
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
                        menuTitle: 'طريقة حساب المواقيت',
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
                        'المذهب الفقهي (وقت العصر)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                          color: primary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SegmentedButton<Madhab>(
                        segments: const [
                          ButtonSegment(value: Madhab.shafi, label: Text('الجمهور (الشافعي)')),
                          ButtonSegment(value: Madhab.hanafi, label: Text('الحنفي')),
                        ],
                        selected: {selectedMadhab},
                        onSelectionChanged: (set) {
                          if (set.isNotEmpty) setModalState(() => selectedMadhab = set.first);
                        },
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'تعديل دقائق الأذان يدوياً (±٥ دقائق)',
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
                          Navigator.of(sheetContext).pop();
                          await cubit.updateCalculationSettings(
                            method: selectedMethod,
                            madhab: selectedMadhab,
                            minuteOffsets: localOffsets,
                          );
                          ToatsHelper.show('تم تحديث المواقيت وإعادة جدولة الأذان وشريط الإشعارات');
                        },
                        child: const Text('حفظ وتحديث المواقيت'),
                      ),
                    ],
                  ),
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
    final hasMissingPermissions = !_locationStatus.isReady || !_notifStatus.allGranted;

    return AppScaffold(
      title: AppStrings.of(context).prayTimes,
      usePadding: false,
      isRootTab: true,
      actions: [
        IconButton(
          tooltip: 'بوصلة القبلة',
          icon: const Icon(Icons.explore_outlined),
          onPressed: () => NavigatorHelper.pushNamed(AppRoutes.qibla),
        ),
        IconButton(
          tooltip: 'التقويم الهجري والأيام البيض',
          icon: const Icon(Icons.calendar_month_rounded),
          onPressed: () => NavigatorHelper.pushNamed(AppRoutes.hijriCalendar),
        ),
        IconButton(
          tooltip: 'طريقة الحساب والمذهب',
          icon: const Icon(Icons.tune_rounded),
          onPressed: () => _showCalculationSettingsSheet(context),
        ),
        BlocBuilder<PrayTimesCubit, PrayTimesState>(
          buildWhen: (prev, curr) => prev.isLoading != curr.isLoading,
          builder: (context, state) {
            return IconButton(
              tooltip: 'تحديث المواقيت',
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
            ToatsHelper.showError(state.errorMessage);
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
                    locationReady: _locationStatus.isReady,
                    notifReady: _notifStatus.allGranted,
                    onTapFix: _fixPermissions,
                  ),
                  const SizedBox(height: 14),
                ],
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
  });

  final bool locationReady;
  final bool notifReady;
  final VoidCallback onTapFix;

  @override
  Widget build(BuildContext context) {
    final warning = context.themeColors.warning;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final message = !locationReady && !notifReady
        ? 'يرجى تفعيل الموقع والإشعارات لحساب مواقيت مدينتك وتشغيل الأذان في وقته.'
        : !locationReady
            ? 'يرجى تفعيل صلاحية الموقع لحساب مواقيت الصلاة بدقة لمنطقتك.'
            : 'يرجى تفعيل صلاحية الإشعارات والمنبهات الدقيقة لتشغيل الأذان.';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: warning.withValues(alpha: 0.65), width: 1.2),
      ),
      child: Row(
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
          const SizedBox(width: 8),
          TextButton(
            onPressed: onTapFix,
            child: Text(
              'تفعيل',
              style: TextStyle(fontWeight: FontWeight.w700, color: warning),
            ),
          ),
        ],
      ),
    );
  }
}
