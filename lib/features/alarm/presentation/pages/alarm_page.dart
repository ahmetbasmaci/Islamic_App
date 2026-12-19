import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/toats_helper.dart';
import '../../../../core/services/device_power_helper.dart';
import '../../../../core/services/notification_scheduler.dart';
import '../../../../core/services/prayer_bar_helper.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../../core/widget/animations/app_motion.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../../../core/widget/modern_dropdown.dart';
import '../../../pray_times/presentation/cubit/pray_times_cubit.dart';
import '../../../pray_times/presentation/widgets/prayer_minute_offsets_sheet.dart';
import '../cubit/alarm_cubit.dart';
import '../widgets/alarm_category_part.dart';

class AlarmPage extends StatefulWidget {
  const AlarmPage({super.key});

  @override
  State<AlarmPage> createState() => _AlarmPageState();
}

class _AlarmPageState extends State<AlarmPage> with WidgetsBindingObserver {
  NotificationPermissionStatus _permissionStatus = const NotificationPermissionStatus(
    notificationsGranted: true,
    exactAlarmsGranted: true,
  );
  AdhanReadinessStatus _readiness = const AdhanReadinessStatus(
    notificationsReady: true,
    batteryExempt: true,
    autostartReady: true,
    isXiaomi: false,
  );
  AdhanVoice _selectedVoice = AdhanVoice.makkah;
  bool _prayerBarEnabled = true;
  bool _promptedOnOpen = false;
  bool _waitingForAutostartReturn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _selectedVoice = context.read<AlarmCubit>().selectedAdhanVoice;
      _checkAndPromptPermissions(autoPrompt: true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _onResumedFromSettings();
    }
  }

  Future<void> _onResumedFromSettings() async {
    await _checkAndPromptPermissions(autoPrompt: false);
    if (!mounted || !_waitingForAutostartReturn) return;
    _waitingForAutostartReturn = false;

    if (!_readiness.autostartReady) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            title: const Text('تأكيد تفعيل التشغيل التلقائي'),
            content: const Text(
              'هل قمت بتفعيل خيار «التشغيل التلقائي» لتطبيق زاد المؤمن في إعدادات شاومي؟',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: const Text('ليس بعد'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('نعم، تم التفعيل'),
              ),
            ],
          ),
        ),
      );
      if (confirmed == true && mounted) {
        await DevicePowerHelper.setAutostartConfirmed(true);
        await _checkAndPromptPermissions(autoPrompt: false);
        ToatsHelper.show('ممتاز! تم تأكيد تفعيل التشغيل التلقائي');
      }
    }
  }

  Future<void> _checkAndPromptPermissions({required bool autoPrompt}) async {
    if (!mounted) return;
    final alarmCubit = context.read<AlarmCubit>();
    final prayCubit = context.read<PrayTimesCubit>();

    var status = await alarmCubit.checkPermissions();
    if (!mounted) return;

    if (!status.allGranted && autoPrompt && !_promptedOnOpen) {
      _promptedOnOpen = true;
      status = await alarmCubit.requestPermissions();
      if (!mounted) return;
      if (!status.allGranted) {
        await _showPermissionNeededDialog(status);
      }
    }

    final readiness = await DevicePowerHelper.evaluateAdhanReadiness(
      notificationsReady: status.allGranted,
    );
    final prayerBarEnabled = await PrayerBarHelper.isEnabled();
    if (!mounted) return;

    setState(() {
      _permissionStatus = status;
      _readiness = readiness;
      _selectedVoice = alarmCubit.selectedAdhanVoice;
      _prayerBarEnabled = prayerBarEnabled;
    });

    if (status.notificationsGranted) {
      unawaited(alarmCubit.syncAllAlarms(prayCubit.state.currentDayPrayDetailesModel));
    }
  }

  Future<void> _showPermissionNeededDialog(NotificationPermissionStatus status) async {
    if (!mounted) return;
    final missingText = !status.notificationsGranted
        ? 'صلاحية الإشعارات مرفوضة حالياً، ولن يتم تشغيل صوت الأذان أو المنبهات بدون تفعيلها.'
        : 'صلاحية المنبهات الدقيقة غير مفعّلة، مما قد يؤخر أو يمنع صوت الأذان في وقته.';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('تفعيل صلاحيات الأذان والمنبهات'),
          content: Text(missingText),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('لاحقاً'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await _handleFixPermissions();
              },
              child: const Text('تفعيل الآن'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleFixPermissions() async {
    final alarmCubit = context.read<AlarmCubit>();
    final before = await alarmCubit.checkPermissions();
    final after = await alarmCubit.requestPermissions();
    if (!mounted) return;

    final readiness = await DevicePowerHelper.evaluateAdhanReadiness(
      notificationsReady: after.allGranted,
    );
    if (!mounted) return;

    setState(() {
      _permissionStatus = after;
      _readiness = readiness;
    });

    if (!after.allGranted &&
        before.notificationsGranted == after.notificationsGranted &&
        before.exactAlarmsGranted == after.exactAlarmsGranted) {
      if (!after.notificationsGranted) {
        await DevicePowerHelper.openNotificationSettings();
      } else if (!after.exactAlarmsGranted) {
        await DevicePowerHelper.openExactAlarmSettings();
      } else {
        await Geolocator.openAppSettings();
      }
    } else if (after.allGranted) {
      final prayCubit = context.read<PrayTimesCubit>();
      await alarmCubit.syncAllAlarms(prayCubit.state.currentDayPrayDetailesModel);
      ToatsHelper.show('تم تفعيل الصلاحيات وجدولة الأذان والمنبهات بنجاح');
    }
  }

  @override
  Widget build(BuildContext context) {
    const parts = [
      AlarmPart.pray,
      AlarmPart.dailyAzkar,
      AlarmPart.quran,
      AlarmPart.fast,
      AlarmPart.hadith,
      AlarmPart.dua,
    ];

    return AppScaffold(
      title: AppStrings.of(context).alarm,
      usePadding: false,
      actions: [
        IconButton(
          tooltip: 'تجربة تنبيه الأذان',
          icon: const Icon(Icons.notifications_active_outlined),
          onPressed: () async {
            final alarmCubit = context.read<AlarmCubit>();
            final status = await alarmCubit.checkPermissions();
            if (!status.notificationsGranted) {
              await _handleFixPermissions();
              return;
            }
            await alarmCubit.showTestAdhanNotification();
            await alarmCubit.scheduleTestAdhanInSeconds(5);
            ToatsHelper.show('تم إرسال تجربة الأذان الفورية وسيصل اختبار مجدول بعد ٥ ثوانٍ');
          },
        ),
      ],
      body: BlocBuilder<AlarmCubit, AlarmState>(
        builder: (context, state) {
          final cubit = context.read<AlarmCubit>();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
            children: [
              if (!_readiness.allCompleted) ...[
                AppFadeSlideIn(
                  index: 0,
                  child: _AdhanReadinessCard(
                    readiness: _readiness,
                    permissionStatus: _permissionStatus,
                    onFixNotifications: _handleFixPermissions,
                    onFixBattery: () async {
                      await DevicePowerHelper.requestIgnoreBatteryOptimizations();
                      await _checkAndPromptPermissions(autoPrompt: false);
                    },
                    onFixAutostart: () async {
                      _waitingForAutostartReturn = true;
                      await DevicePowerHelper.openXiaomiAutostartSettings();
                    },
                    onOpenNotificationSettings: () =>
                        DevicePowerHelper.openNotificationSettings(),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              AppFadeSlideIn(
                index: 1,
                child: _AdhanVoiceSelectorCard(
                  selectedVoice: _selectedVoice,
                  onSelectVoice: (voice) async {
                    final prayCubit = context.read<PrayTimesCubit>();
                    setState(() => _selectedVoice = voice);
                    await cubit.selectAdhanVoice(
                      voice,
                      todayPrayers: prayCubit.state.currentDayPrayDetailesModel,
                    );
                    ToatsHelper.show('تم اختيار ${voice.titleAr} وتحديث جدول الأذان');
                  },
                  onPreviewVoice: () async {
                    final status = await cubit.checkPermissions();
                    if (!status.notificationsGranted) {
                      await _handleFixPermissions();
                      return;
                    }
                    await cubit.showTestAdhanNotification();
                  },
                ),
              ),
              const SizedBox(height: 14),
              AppFadeSlideIn(
                index: 2,
                child: _PersistentPrayerBarToggleCard(
                  enabled: _prayerBarEnabled,
                  onChanged: (val) async {
                    final prayCubit = context.read<PrayTimesCubit>();
                    setState(() => _prayerBarEnabled = val);
                    await PrayerBarHelper.setEnabled(
                      val,
                      dayModel: prayCubit.state.currentDayPrayDetailesModel,
                    );
                    ToatsHelper.show(
                      val
                          ? 'تم تفعيل شريط مواقيت الصلاة الدائم في الإشعارات'
                          : 'تم إيقاف شريط مواقيت الصلاة في الإشعارات',
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              AppFadeSlideIn(
                index: 3,
                child: _AdjustAdhanMinutesCard(
                  onTap: () => PrayerMinuteOffsetsEditor.showSheet(context),
                ),
              ),
              const SizedBox(height: 16),
              ...List.generate(parts.length, (index) {
                return AppFadeSlideIn(
                  index: index + 4,
                  child: AlarmCategoryPart(
                    alarmPartModel: cubit.getAlarmPart(parts[index]),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

class _AdjustAdhanMinutesCard extends StatelessWidget {
  const _AdjustAdhanMinutesCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.more_time_rounded, color: primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'تقديم وتأخير وقت الأذان (±٥ دقائق)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: context.themeColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'اضبط الفجر والظهر والعصر والمغرب والعشاء يدوياً حسب منطقتك',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: context.themeColors.onBackground.withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 15,
                color: context.themeColors.onBackground.withValues(alpha: 0.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PersistentPrayerBarToggleCard extends StatelessWidget {
  const _PersistentPrayerBarToggleCard({
    required this.enabled,
    required this.onChanged,
  });

  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.view_agenda_outlined, color: primary, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'شريط المواقيت الدائم في الإشعارات',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.themeColors.onBackground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'يعرض التاريخ الهجري وموعد الصلاة والوقت المتبقي أو المنقضي (حتى ٢٠ دقيقة بعد الأذان)',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: context.themeColors.onBackground.withValues(alpha: 0.62),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Switch.adaptive(
            activeTrackColor: primary,
            value: enabled,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _AdhanVoiceSelectorCard extends StatelessWidget {
  const _AdhanVoiceSelectorCard({
    required this.selectedVoice,
    required this.onSelectVoice,
    required this.onPreviewVoice,
  });

  final AdhanVoice selectedVoice;
  final ValueChanged<AdhanVoice> onSelectVoice;
  final VoidCallback onPreviewVoice;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.volume_up_rounded, color: primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'صوت المؤذّن',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: context.themeColors.onBackground,
                      ),
                    ),
                    Text(
                      'اختر من بين ٥ أصوات أذان مختلفة',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.themeColors.onBackground.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: primary,
                ),
                onPressed: onPreviewVoice,
                icon: const Icon(Icons.play_circle_outline_rounded, size: 19),
                label: const Text('استماع'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppModernDropdown<AdhanVoice>(
            value: selectedVoice,
            leadingIcon: Icons.mosque_rounded,
            menuTitle: 'اختر صوت الأذان',
            maxMenuHeight: context.height * 0.45,
            onChanged: onSelectVoice,
            items: AdhanVoice.values
                .map(
                  (v) => AppModernDropdownItem<AdhanVoice>(
                    value: v,
                    label: v.titleAr,
                    subtitle: v.subtitleAr,
                    leading: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.graphic_eq_rounded, size: 15, color: primary),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }
}

class _AdhanReadinessCard extends StatelessWidget {
  const _AdhanReadinessCard({
    required this.readiness,
    required this.permissionStatus,
    required this.onFixNotifications,
    required this.onFixBattery,
    required this.onFixAutostart,
    required this.onOpenNotificationSettings,
  });

  final AdhanReadinessStatus readiness;
  final NotificationPermissionStatus permissionStatus;
  final VoidCallback onFixNotifications;
  final VoidCallback onFixBattery;
  final VoidCallback onFixAutostart;
  final VoidCallback onOpenNotificationSettings;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final primary = context.themeColors.primary;
    final success = context.themeColors.success;
    final warning = context.themeColors.warning;
    final allDone = readiness.allCompleted;
    final accent = allDone ? success : warning;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: allDone ? success.withValues(alpha: 0.45) : warning.withValues(alpha: 0.65),
          width: allDone ? 1.1 : 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  allDone ? Icons.verified_rounded : Icons.shield_outlined,
                  color: accent,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      allDone
                          ? 'جاهزية الأذان مكتملة'
                          : 'إعدادات موثوقية الأذان',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: allDone ? success : context.themeColors.onBackground,
                      ),
                    ),
                    Text(
                      allDone
                          ? 'جميع الإذونات اللازمة مفعّلة بنجاح'
                          : 'أكمل الخطوات التالية لضمان عمل الأذان في وقته بدقة',
                      style: TextStyle(
                        fontSize: 12,
                        color: context.themeColors.onBackground.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  allDone
                      ? 'تم ${readiness.completedCount.arabicNumber} من ${readiness.totalCount.arabicNumber}'
                      : 'أنجزت ${readiness.completedCount.arabicNumber} من ${readiness.totalCount.arabicNumber}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: readiness.completedCount / readiness.totalCount,
              minHeight: 6,
              backgroundColor: accent.withValues(alpha: 0.14),
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          const SizedBox(height: 12),
          _stepTile(
            context: context,
            done: readiness.notificationsReady,
            title: 'الإشعارات والمنبهات الدقيقة',
            actionLabel: 'تفعيل',
            onTap: onFixNotifications,
            doneColor: success,
            pendingColor: warning,
          ),
          const SizedBox(height: 6),
          _stepTile(
            context: context,
            done: readiness.batteryExempt,
            title: 'إلغاء قيود توفير البطارية',
            actionLabel: 'تفعيل',
            onTap: onFixBattery,
            doneColor: success,
            pendingColor: warning,
          ),
          const SizedBox(height: 6),
          _stepTile(
            context: context,
            done: readiness.autostartReady,
            title: 'إذن التشغيل التلقائي (شاومي)',
            actionLabel: 'تفعيل الآن',
            onTap: onFixAutostart,
            doneColor: success,
            pendingColor: warning,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: primary,
                padding: const EdgeInsets.symmetric(horizontal: 6),
              ),
              onPressed: onOpenNotificationSettings,
              icon: const Icon(Icons.notifications_active_outlined, size: 16),
              label: const Text('إعدادات إشعارات التطبيق والصوت'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepTile({
    required BuildContext context,
    required bool done,
    required String title,
    required String actionLabel,
    required VoidCallback onTap,
    required Color doneColor,
    required Color pendingColor,
  }) {
    final onBg = context.themeColors.onBackground;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: (done ? doneColor : pendingColor).withValues(alpha: context.isDark ? 0.1 : 0.06),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        children: [
          Icon(
            done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
            size: 19,
            color: done ? doneColor : pendingColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13,
                fontWeight: done ? FontWeight.w600 : FontWeight.w700,
                color: done ? onBg.withValues(alpha: 0.78) : onBg,
              ),
            ),
          ),
          if (!done)
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: pendingColor,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              ),
              onPressed: onTap,
              child: Text(
                actionLabel,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            )
          else
            Text(
              'مفعّل',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: doneColor,
              ),
            ),
        ],
      ),
    );
  }
}
