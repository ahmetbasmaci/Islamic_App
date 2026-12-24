import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/toats_helper.dart';
import '../../../../core/services/device_power_helper.dart';
import '../../../../core/services/native_adhan_engine.dart';
import '../../../../core/services/notification_scheduler.dart';
import '../../../../core/services/prayer_auto_mute_config.dart';
import '../../../../core/services/prayer_bar_helper.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../../core/widget/animations/app_motion.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../../../core/widget/modern_dropdown.dart';
import '../../../pray_times/presentation/cubit/pray_times_cubit.dart';
import '../../../pray_times/presentation/widgets/prayer_minute_offsets_sheet.dart';
import '../cubit/alarm_cubit.dart';
import '../widgets/alarm_category_part.dart';
import '../widgets/prayer_auto_mute_card.dart';
import '../widgets/prayer_auto_mute_sheet.dart';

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
  NotificationSoundHealth _soundHealth = NotificationSoundHealth.healthy;
  AdhanVoice _selectedVoice = AdhanVoice.makkah;
  bool _prayerBarEnabled = true;
  PrayerAutoMuteSettings _autoMuteSettings = PrayerAutoMuteSettings.defaults();
  bool _dndGranted = true;
  bool _isCurrentlyMuted = false;
  bool _shakeToSilenceEnabled = true;
  bool _promptedOnOpen = false;
  bool _waitingForAutostartReturn = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final cubit = context.read<AlarmCubit>();
      _selectedVoice = cubit.selectedAdhanVoice;
      _autoMuteSettings = cubit.autoMuteSettings;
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
      final s = AppStrings.of(context);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(s.prayerAutostartDialogTitle),
          content: Text(s.prayerAutostartDialogBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(s.prayerNotYet),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(s.prayerYesEnabled),
            ),
          ],
        ),
      );
      if (confirmed == true && mounted) {
        await DevicePowerHelper.setAutostartConfirmed(true);
        await _checkAndPromptPermissions(autoPrompt: false);
        if (!mounted) return;
        ToatsHelper.show(AppStrings.of(context).prayerAutostartConfirmedToast);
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
    final soundHealth = await DevicePowerHelper.checkNotificationSoundHealth();
    final prayerBarEnabled = await PrayerBarHelper.isEnabled();
    final dndGranted = await NativeAdhanEngine.isDndAccessGranted();
    final isCurrentlyMuted = await NativeAdhanEngine.isCurrentlyMuted();
    final shakeEnabled = await alarmCubit.isShakeToSilenceEnabled();
    if (!mounted) return;

    setState(() {
      _permissionStatus = status;
      _readiness = readiness;
      _soundHealth = soundHealth;
      _selectedVoice = alarmCubit.selectedAdhanVoice;
      _autoMuteSettings = alarmCubit.autoMuteSettings;
      _prayerBarEnabled = prayerBarEnabled;
      _dndGranted = dndGranted;
      _isCurrentlyMuted = isCurrentlyMuted;
      _shakeToSilenceEnabled = shakeEnabled;
    });

    if (status.notificationsGranted) {
      unawaited(alarmCubit.syncAllAlarms(prayCubit.state.currentDayPrayDetailesModel));
    }
  }

  Future<void> _showPermissionNeededDialog(NotificationPermissionStatus status) async {
    if (!mounted) return;
    final s = AppStrings.of(context);
    final missingText = !status.notificationsGranted
        ? s.prayerNotificationsDeniedDesc
        : s.prayerExactAlarmsDeniedDesc;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(s.prayerEnablePermissionsTitle),
        content: Text(missingText),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(s.prayerLater),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await _handleFixPermissions();
            },
            child: Text(s.prayerEnableNow),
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
      if (!kIsWeb && Platform.isAndroid) {
        if (!after.notificationsGranted) {
          await DevicePowerHelper.openNotificationSettings();
        } else if (!after.exactAlarmsGranted) {
          await DevicePowerHelper.openExactAlarmSettings();
        } else {
          await Geolocator.openAppSettings();
        }
      } else {
        await Geolocator.openAppSettings();
      }
    } else if (after.allGranted) {
      final prayCubit = context.read<PrayTimesCubit>();
      await alarmCubit.syncAllAlarms(prayCubit.state.currentDayPrayDetailesModel);
      if (!mounted) return;
      ToatsHelper.show(AppStrings.of(context).prayerPermissionsEnabledToast);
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

    final s = AppStrings.of(context);
    return AppScaffold(
      title: s.alarm,
      usePadding: false,
      actions: [
        IconButton(
          tooltip: s.prayerTestAdhanTooltip,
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
            final health = await DevicePowerHelper.checkNotificationSoundHealth();
            if (!context.mounted) return;
            setState(() => _soundHealth = health);
            final strings = AppStrings.of(context);
            ToatsHelper.show(
              health.allVolumesZero
                  ? strings.prayerSoundVolumeZeroToast
                  : strings.prayerTestAdhanSentToast,
            );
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
              if (_soundHealth.needsUserAttention) ...[
                AppFadeSlideIn(
                  index: 0,
                  child: _SoundHealthWarningCard(
                    health: _soundHealth,
                    onFixChannel: () => DevicePowerHelper.openChannelSettings(
                      _soundHealth.mutedChannelId,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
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
                    onFixDnd: () => NativeAdhanEngine.openDndAccessSettings(),
                    onOpenNotificationSettings: () =>
                        (!kIsWeb && Platform.isAndroid)
                            ? DevicePowerHelper.openNotificationSettings()
                            : Geolocator.openAppSettings(),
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
                    if (!context.mounted) return;
                    final strings = AppStrings.of(context);
                    ToatsHelper.show(
                      strings.prayerAdhanVoiceSelectedToast(voice.localizedTitle(strings)),
                    );
                  },
                  onPreviewVoice: () async {
                    final status = await cubit.checkPermissions();
                    if (!status.notificationsGranted) {
                      await _handleFixPermissions();
                      return;
                    }
                    await cubit.showTestAdhanNotification();
                    final health = await DevicePowerHelper.checkNotificationSoundHealth();
                    if (!context.mounted) return;
                    setState(() => _soundHealth = health);
                    if (health.allVolumesZero) {
                      ToatsHelper.show(AppStrings.of(context).prayerSoundVolumeZeroToast);
                    }
                  },
                ),
              ),
              const SizedBox(height: 14),
              if (!kIsWeb && Platform.isAndroid) ...[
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
                      if (!context.mounted) return;
                      final strings = AppStrings.of(context);
                      ToatsHelper.show(
                        val
                            ? strings.prayerBarEnabledToast
                            : strings.prayerBarDisabledToast,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                AppFadeSlideIn(
                  index: 3,
                  child: PrayerAutoMuteCard(
                    settings: _autoMuteSettings,
                    dndGranted: _dndGranted,
                    isCurrentlyMuted: _isCurrentlyMuted,
                    onToggleEnabled: (val) async {
                      final prayCubit = context.read<PrayTimesCubit>();
                      final updated = _autoMuteSettings.copyWith(enabled: val);
                      setState(() => _autoMuteSettings = updated);
                      await cubit.saveAutoMuteSettings(
                        updated,
                        todayPrayers: prayCubit.state.currentDayPrayDetailesModel,
                      );
                      if (val && !_dndGranted) {
                        await NativeAdhanEngine.openDndAccessSettings();
                      }
                      final mutedNow = await NativeAdhanEngine.isCurrentlyMuted();
                      if (!context.mounted) return;
                      setState(() => _isCurrentlyMuted = mutedNow);
                      final strings = AppStrings.of(context);
                      ToatsHelper.show(
                        val
                            ? strings.prayerAutoMuteSavedToast
                            : strings.prayerAutoMuteDisabledToast,
                      );
                    },
                    onOpenCustomizer: () {
                      final prayCubit = context.read<PrayTimesCubit>();
                      PrayerAutoMuteSheet.show(
                        context,
                        initialSettings: _autoMuteSettings,
                        todayPrayers: prayCubit.state.currentDayPrayDetailesModel,
                        dndGranted: _dndGranted,
                        onRequestDndAccess: () =>
                            NativeAdhanEngine.openDndAccessSettings(),
                        onSave: (saved) async {
                          setState(() => _autoMuteSettings = saved);
                          await cubit.saveAutoMuteSettings(
                            saved,
                            todayPrayers: prayCubit.state.currentDayPrayDetailesModel,
                          );
                          if (saved.enabled && !_dndGranted) {
                            await NativeAdhanEngine.openDndAccessSettings();
                          }
                          if (!context.mounted) return;
                          ToatsHelper.show(AppStrings.of(context).prayerAutoMuteSavedToast);
                        },
                      );
                    },
                    onRequestDndAccess: () =>
                        NativeAdhanEngine.openDndAccessSettings(),
                    onUnmuteNow: () async {
                      await NativeAdhanEngine.unmuteNow();
                      if (!context.mounted) return;
                      setState(() => _isCurrentlyMuted = false);
                      ToatsHelper.show(AppStrings.of(context).prayerAutoMuteUnmutedToast);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                AppFadeSlideIn(
                  index: 4,
                  child: ShakeToSilenceCard(
                    enabled: _shakeToSilenceEnabled,
                    onChanged: (val) async {
                      setState(() => _shakeToSilenceEnabled = val);
                      await cubit.setShakeToSilenceEnabled(val);
                      if (!context.mounted) return;
                      final strings = AppStrings.of(context);
                      ToatsHelper.show(
                        val
                            ? strings.prayerShakeSilenceOnToast
                            : strings.prayerShakeSilenceOffToast,
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
              ],
              AppFadeSlideIn(
                index: 5,
                child: _AdjustAdhanMinutesCard(
                  onTap: () => PrayerMinuteOffsetsEditor.showSheet(context),
                ),
              ),
              const SizedBox(height: 16),
              ...List.generate(parts.length, (index) {
                return AppFadeSlideIn(
                  index: index + 6,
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
                      AppStrings.of(context).prayerAdjustMinutesTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: context.themeColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppStrings.of(context).prayerAdjustMinutesSubtitle,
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
                  AppStrings.of(context).prayerBarCardTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: context.themeColors.onBackground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.of(context).prayerBarCardSubtitle,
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
                      AppStrings.of(context).prayerMuezzinVoiceTitle,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: context.themeColors.onBackground,
                      ),
                    ),
                    Text(
                      AppStrings.of(context).prayerMuezzinVoiceSubtitle,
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
                label: Text(AppStrings.of(context).prayerListen),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AppModernDropdown<AdhanVoice>(
            value: selectedVoice,
            leadingIcon: Icons.mosque_rounded,
            menuTitle: AppStrings.of(context).prayerChooseAdhanVoice,
            maxMenuHeight: context.height * 0.45,
            onChanged: onSelectVoice,
            items: AdhanVoice.values
                .map(
                  (v) => AppModernDropdownItem<AdhanVoice>(
                    value: v,
                    label: v.titleFor(context),
                    subtitle: v.subtitleFor(context),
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
    required this.onFixDnd,
    required this.onOpenNotificationSettings,
  });

  final AdhanReadinessStatus readiness;
  final NotificationPermissionStatus permissionStatus;
  final VoidCallback onFixNotifications;
  final VoidCallback onFixBattery;
  final VoidCallback onFixAutostart;
  final VoidCallback onFixDnd;
  final VoidCallback onOpenNotificationSettings;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final primary = context.themeColors.primary;
    final success = context.themeColors.success;
    final warning = context.themeColors.warning;
    final allDone = readiness.allCompleted;
    final accent = allDone ? success : warning;

    final s = AppStrings.of(context);
    final locale = context.localeCode;
    final doneStr = readiness.completedCount.localizedNumber(locale);
    final totalStr = readiness.totalCount.localizedNumber(locale);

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
                          ? s.prayerReadinessCompleteTitle
                          : s.prayerReadinessIncompleteTitle,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: allDone ? success : context.themeColors.onBackground,
                      ),
                    ),
                    Text(
                      allDone
                          ? s.prayerReadinessCompleteSubtitle
                          : s.prayerReadinessIncompleteSubtitle,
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
                      ? s.prayerReadinessDoneCount(doneStr, totalStr)
                      : s.prayerReadinessProgressCount(doneStr, totalStr),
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
            title: s.prayerStepNotifications,
            actionLabel: s.prayerEnableAction,
            onTap: onFixNotifications,
            doneColor: success,
            pendingColor: warning,
          ),
          const SizedBox(height: 6),
          _stepTile(
            context: context,
            done: readiness.batteryExempt,
            title: s.prayerStepBattery,
            actionLabel: s.prayerEnableAction,
            onTap: onFixBattery,
            doneColor: success,
            pendingColor: warning,
          ),
          const SizedBox(height: 6),
          _stepTile(
            context: context,
            done: readiness.autostartReady,
            title: s.prayerStepAutostart,
            actionLabel: s.prayerEnableNow,
            onTap: onFixAutostart,
            doneColor: success,
            pendingColor: warning,
          ),
          const SizedBox(height: 6),
          _stepTile(
            context: context,
            done: readiness.dndAccessReady,
            title: s.prayerStepDndAutoMute,
            actionLabel: s.prayerEnableAction,
            onTap: onFixDnd,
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
              label: Text(s.prayerNotificationSettingsBtn),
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
              AppStrings.of(context).prayerEnabledStatus,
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

class _SoundHealthWarningCard extends StatelessWidget {
  const _SoundHealthWarningCard({
    required this.health,
    required this.onFixChannel,
  });

  final NotificationSoundHealth health;
  final VoidCallback onFixChannel;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    const warnColor = Color(0xFFD97706);
    final onBg = context.themeColors.onBackground;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: warnColor.withValues(alpha: isDark ? 0.14 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: warnColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.volume_off_rounded, color: warnColor, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  s.prayerSoundMutedTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: onBg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            health.channelsMuted
                ? s.prayerSoundMutedChannelBody
                : s.prayerSoundVolumeZeroBody,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: onBg.withValues(alpha: 0.78),
            ),
          ),
          if (health.channelsMuted) ...[
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: warnColor,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: onFixChannel,
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: Text(
                  s.prayerSoundOpenChannelBtn,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
