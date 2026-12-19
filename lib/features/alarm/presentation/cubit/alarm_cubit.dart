import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/services/notification_scheduler.dart';
import 'package:zad_almumin/features/alarm/domain/usecases/update_alarm_model_use_case.dart';

import '../../../../core/utils/enums/enums.dart';
import '../../../../core/utils/params/params.dart';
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

  AlarmPartModel getAlarmPart(AlarmPart aLarmType) {
    final result = _getAlarmPartDataUseCase.call(
      GetAlarmDataPartParams(aLarmType: aLarmType),
    );
    return result.fold(
      (l) => AlarmPartModel.empty(),
      (r) => r,
    );
  }

  void updateAlarmModel(AlarmModel alarmModel) {
    _updateAlarmModelUseCase.call(UpdateAlarmModelParams(alarmModel: alarmModel));
    unawaited(_notificationScheduler?.syncAlarm(alarmModel));
    emit(AlarmUpdatedState(alarmModel));
  }

  void triggerAlarmActivation(AlarmModel alarmModel) {
    alarmModel.isActive = !alarmModel.isActive;
    updateAlarmModel(alarmModel);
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
