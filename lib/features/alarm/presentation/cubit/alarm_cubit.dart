import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/services/notification_scheduler.dart';
import 'package:zad_almumin/features/alarm/domain/usecases/update_alarm_model_use_case.dart';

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

  /// Syncs every alarm category (non-adhan + adhan using today's actual prayer times).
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
        await _notificationScheduler?.syncAlarm(model);
      }
    }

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

  void updateAlarmModel(
    AlarmModel alarmModel, {
    CurrentDayPrayDetailesModel? todayPrayers,
  }) {
    _updateAlarmModelUseCase.call(UpdateAlarmModelParams(alarmModel: alarmModel));
    if (alarmModel.alarmType.isAdhanType && todayPrayers != null) {
      final prayPart = getAlarmPart(AlarmPart.pray);
      final enabledMap = <AlarmType, bool>{
        for (final model in prayPart.alarmModels) model.alarmType: model.isActive,
      };
      unawaited(_notificationScheduler?.scheduleDailyPrayerAlarms(
        todayPrayers,
        enabledMap: enabledMap,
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
