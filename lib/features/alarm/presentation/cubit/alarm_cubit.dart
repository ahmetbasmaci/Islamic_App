import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/services/native_adhan_engine.dart';
import 'package:zad_almumin/core/services/notification_scheduler.dart';
import 'package:zad_almumin/core/services/prayer_auto_mute_config.dart';
import 'package:zad_almumin/features/alarm/domain/usecases/update_alarm_model_use_case.dart';
import 'package:zad_almumin/src/injection_container.dart';

import '../../../../core/extentions/extentions.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../../core/utils/params/params.dart';
import '../../../pray_times/data/models/current_day_pray_detailes_model.dart';
import '../../../pray_times/data/models/time.dart';
import '../../data/models/alarm_model.dart';
import '../../data/models/alarm_part_model.dart';
import '../../domain/usecases/get_alarm_part_data_use_case.dart';

part 'alarm_state.dart';

class AlarmCubit extends Cubit<AlarmState> {
  final GetAlarmPartDataUseCase _getAlarmPartDataUseCase;
  final UpdateAlarmModelUseCase _updateAlarmModelUseCase;
  final INotificationScheduler? _notificationScheduler;

  AlarmCubit({
    required GetAlarmPartDataUseCase getAlarmPartDataUseCase,
    required UpdateAlarmModelUseCase triggerAlarmActivatingUseCase,
    INotificationScheduler? notificationScheduler,
  })  : _notificationScheduler = notificationScheduler,
        _updateAlarmModelUseCase = triggerAlarmActivatingUseCase,
        _getAlarmPartDataUseCase = getAlarmPartDataUseCase,
        super(AlarmInitial());

  Future<NotificationPermissionStatus> checkPermissions() async {
    return await _notificationScheduler?.checkPermissions() ??
        const NotificationPermissionStatus(
          notificationsGranted: true,
          exactAlarmsGranted: true,
        );
  }

  Future<NotificationPermissionStatus> requestPermissions() async {
    return await _notificationScheduler?.requestPermissions() ??
        const NotificationPermissionStatus(
          notificationsGranted: true,
          exactAlarmsGranted: true,
        );
  }

  Future<void> showTestAdhanNotification() async {
    await _notificationScheduler?.showTestAdhanNotification();
  }

  Future<void> scheduleTestAdhanInSeconds(int seconds) async {
    await _notificationScheduler?.scheduleTestAdhanInSeconds(seconds);
  }

  AdhanVoice get selectedAdhanVoice =>
      _notificationScheduler?.getSelectedAdhanVoice() ?? AdhanVoice.makkah;

  PrayerAutoMuteSettings get autoMuteSettings =>
      PrayerAutoMuteSettings.readFrom(GetItManager.instance.localStorage);

  Future<void> saveAutoMuteSettings(
    PrayerAutoMuteSettings settings, {
    CurrentDayPrayDetailesModel? todayPrayers,
  }) async {
    await PrayerAutoMuteSettings.writeTo(GetItManager.instance.localStorage, settings);
    if (todayPrayers != null) {
      await _notificationScheduler?.syncAutoMuteForDay(todayPrayers);
    } else if (!settings.enabled) {
      await NativeAdhanEngine.unmuteNow();
    }
  }

  Future<bool> isShakeToSilenceEnabled() async {
    return await _notificationScheduler?.isShakeToSilenceEnabled() ?? true;
  }

  Future<void> setShakeToSilenceEnabled(bool enabled) async {
    await _notificationScheduler?.setShakeToSilenceEnabled(enabled);
  }

  Future<void> selectAdhanVoice(
    AdhanVoice voice, {
    CurrentDayPrayDetailesModel? todayPrayers,
  }) async {
    await _notificationScheduler?.setSelectedAdhanVoice(voice);
    if (todayPrayers != null) {
      final prayPart = getAlarmPart(AlarmPart.pray);
      final enabledMap = <AlarmType, bool>{
        for (final model in prayPart.alarmModels) model.alarmType: model.isActive,
      };
      await _notificationScheduler?.scheduleDailyPrayerAlarms(
        todayPrayers,
        enabledMap: enabledMap,
      );
    }
  }

  AlarmPartModel getAlarmPart(AlarmPart aLarmType) {
    final result = _getAlarmPartDataUseCase.call(
      GetAlarmDataPartParams(aLarmType: aLarmType),
    );
    return result.fold(
      (l) => AlarmPartModel.empty(),
      (r) => r,
    );
  }

  Map<AlarmType, bool> _buildPrayerLinkedEnabledMap() {
    final prayPart = getAlarmPart(AlarmPart.pray);
    final dailyAzkarPart = getAlarmPart(AlarmPart.dailyAzkar);
    return <AlarmType, bool>{
      for (final model in prayPart.alarmModels) model.alarmType: model.isActive,
      for (final model in dailyAzkarPart.alarmModels)
        if (model.alarmType == AlarmType.morningAzkar ||
            model.alarmType == AlarmType.eveningAzkar)
          model.alarmType: model.isActive,
    };
  }

  /// Syncs every alarm category (non-adhan + adhan & auto morning/evening azkar using today's prayer times).
  Future<void> syncAllAlarms(CurrentDayPrayDetailesModel? todayPrayers) async {
    const nonPrayParts = [
      AlarmPart.dailyAzkar,
      AlarmPart.quran,
      AlarmPart.fast,
      AlarmPart.hadith,
      AlarmPart.dua,
    ];
    for (final part in nonPrayParts) {
      for (final model in getAlarmPart(part).alarmModels) {
        final isAutoAzkar = model.alarmType == AlarmType.morningAzkar ||
            model.alarmType == AlarmType.eveningAzkar;
        if (isAutoAzkar && todayPrayers != null) continue;
        await _notificationScheduler?.syncAlarm(model);
      }
    }

    if (todayPrayers != null) {
      await _notificationScheduler?.scheduleDailyPrayerAlarms(
        todayPrayers,
        enabledMap: _buildPrayerLinkedEnabledMap(),
      );
    }
  }

  void updateAlarmModel(
    AlarmModel alarmModel, {
    CurrentDayPrayDetailesModel? todayPrayers,
  }) {
    _updateAlarmModelUseCase.call(UpdateAlarmModelParams(alarmModel: alarmModel));
    final isPrayerLinked = alarmModel.alarmType.isAdhanType ||
        alarmModel.alarmType == AlarmType.morningAzkar ||
        alarmModel.alarmType == AlarmType.eveningAzkar;
    if (isPrayerLinked && todayPrayers != null) {
      unawaited(_notificationScheduler?.scheduleDailyPrayerAlarms(
        todayPrayers,
        enabledMap: _buildPrayerLinkedEnabledMap(),
      ));
    } else {
      unawaited(_notificationScheduler?.syncAlarm(alarmModel));
    }
    emit(AlarmUpdatedState(alarmModel));
  }

  void triggerAlarmActivation(
    AlarmModel alarmModel, {
    CurrentDayPrayDetailesModel? todayPrayers,
  }) {
    alarmModel.isActive = !alarmModel.isActive;
    updateAlarmModel(alarmModel, todayPrayers: todayPrayers);
  }

  void updateAlarmTime(PeriodicAlarmModel alarmModel, Time time) {
    alarmModel.time = time;
    updateAlarmModel(alarmModel);
  }

  void updateAlarmRepeated(RepeatedAlarmModel alarmModel, RepeatAlarmType newValue) {
    alarmModel.repeatAlarmType = newValue;
    updateAlarmModel(alarmModel);
  }
}
