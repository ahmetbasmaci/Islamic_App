import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/toats_helper.dart';
import '../../../../core/services/notification_scheduler.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../../core/widget/animations/app_motion.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../../pray_times/presentation/cubit/pray_times_cubit.dart';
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
  bool _promptedOnOpen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkAndPromptPermissions(autoPrompt: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAndPromptPermissions(autoPrompt: false);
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

    if (!mounted) return;
    setState(() => _permissionStatus = status);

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
      builder: (dialogContext) => AlertDialog(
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
    );
  }

  Future<void> _handleFixPermissions() async {
    final alarmCubit = context.read<AlarmCubit>();
    final before = await alarmCubit.checkPermissions();
    final after = await alarmCubit.requestPermissions();
    if (!mounted) return;

    setState(() => _permissionStatus = after);
    if (!after.allGranted &&
        before.notificationsGranted == after.notificationsGranted &&
        before.exactAlarmsGranted == after.exactAlarmsGranted) {
      await Geolocator.openAppSettings();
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
            final status = await context.read<AlarmCubit>().checkPermissions();
            if (!status.notificationsGranted) {
              await _handleFixPermissions();
              return;
            }
            if (!context.mounted) return;
            await context.read<AlarmCubit>().showTestAdhanNotification();
            ToatsHelper.show('تم إرسال تنبيه تجريبي بصوت الأذان');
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
              if (!_permissionStatus.allGranted)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _PermissionAlertBanner(
                    title: !_permissionStatus.notificationsGranted
                        ? 'الإشعارات غير مفعّلة'
                        : 'صلاحية المنبهات الدقيقة مطلوبة',
                    subtitle: !_permissionStatus.notificationsGranted
                        ? 'فعّل صلاحية الإشعارات حتى يعمل الأذان والمنبهات في موعدها.'
                        : 'فعّل المنبهات الدقيقة لضمان عمل الأذان في وقته دون تأخير.',
                    onAction: _handleFixPermissions,
                  ),
                ),
              ...List.generate(parts.length, (index) {
                return AppFadeSlideIn(
                  index: index,
                  child: AlarmCategoryPart(
                    alarmPartModel: cubit.getAlarmPart(parts[index]),
                  ),
                );
              }),
              const SizedBox(height: 4),
              _BatteryReliabilityCard(
                onOpenSettings: () => Geolocator.openAppSettings(),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BatteryReliabilityCard extends StatelessWidget {
  const _BatteryReliabilityCard({required this.onOpenSettings});

  final VoidCallback onOpenSettings;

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
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.battery_saver_rounded, color: primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'لضمان عمل أذان الفجر على أجهزة شاومي وأندرويد',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: context.themeColors.onBackground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'اجعل موفر البطارية «بلا قيود» وفعّل التشغيل التلقائي من إعدادات التطبيق.',
                  style: TextStyle(
                    fontSize: 12,
                    color: context.themeColors.onBackground.withValues(alpha: 0.68),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          TextButton(
            onPressed: onOpenSettings,
            child: const Text('الإعدادات'),
          ),
        ],
      ),
    );
  }
}

class _PermissionAlertBanner extends StatelessWidget {
  const _PermissionAlertBanner({
    required this.title,
    required this.subtitle,
    required this.onAction,
  });

  final String title;
  final String subtitle;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final warning = context.themeColors.warning;
    final surface = AppThemes.cardSurface(context.theme.brightness);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: warning.withValues(alpha: 0.65), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: warning.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.notifications_off_outlined, color: warning, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: warning,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: context.themeColors.onBackground.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  onPressed: onAction,
                  child: const Text('تفعيل الصلاحيات'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
