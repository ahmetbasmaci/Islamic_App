import 'dart:async';

import 'package:adhan/adhan.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/packages/local_storage/local_storage.dart';
import 'package:zad_almumin/core/services/notification_scheduler.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/core/utils/params/params.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';
import '../../../../core/packages/location_detector/location_detector.dart';
import '../../data/models/current_day_pray_detailes_model.dart';
import '../../data/models/praies_in_day_model.dart';
import '../../data/models/pray_time_model.dart';
import '../../domain/usecases/get_pray_time_use_case.dart';

part 'pray_times_state.dart';

class PrayTimesCubit extends Cubit<PrayTimesState> {
  static const double _defaultMakkahLat = 21.4225;
  static const double _defaultMakkahLng = 39.8262;

  final ILocationDetector locationDetector;
  final GetPrayTimeUseCase getPrayTimeseCase;
  final ILocalStorage? localStorage;
  final INotificationScheduler? notificationScheduler;

  DateTime currentPageDate = DateTime.now();
  Timer? _countdownTimer;

  PrayTimesCubit({
    required this.locationDetector,
    required this.getPrayTimeseCase,
    this.localStorage,
    this.notificationScheduler,
  }) : super(PrayTimesState.initial());

  CalculationMethod get selectedMethod {
    final saved = localStorage?.read<String>(AppStorageKeys.prayerCalculationMethod);
    if (saved == null || saved.isEmpty) return CalculationMethod.muslim_world_league;
    return CalculationMethod.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => CalculationMethod.muslim_world_league,
    );
  }

  Madhab get selectedMadhab {
    final saved = localStorage?.read<String>(AppStorageKeys.prayerMadhab);
    if (saved == null || saved.isEmpty) return Madhab.shafi;
    return Madhab.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => Madhab.shafi,
    );
  }

  Future<void> updateCalculationSettings({
    CalculationMethod? method,
    Madhab? madhab,
  }) async {
    if (method != null) {
      await localStorage?.write(AppStorageKeys.prayerCalculationMethod, method.name);
    }
    if (madhab != null) {
      await localStorage?.write(AppStorageKeys.prayerMadhab, madhab.name);
    }
    await _updatePrayerTimes(currentPageDate);
  }

  Future<LocationPermissionStatus> checkLocationPermission() =>
      locationDetector.checkPermissionStatus();

  Future<LocationPermissionStatus> requestLocationPermission() =>
      locationDetector.requestPermissionOrOpenSettings();

  Future<NotificationPermissionStatus> checkNotificationPermissions() async {
    return await notificationScheduler?.checkPermissions() ??
        const NotificationPermissionStatus(
          notificationsGranted: true,
          exactAlarmsGranted: true,
        );
  }

  Future<NotificationPermissionStatus> requestNotificationPermissions() async {
    return await notificationScheduler?.requestPermissions() ??
        const NotificationPermissionStatus(
          notificationsGranted: true,
          exactAlarmsGranted: true,
        );
  }

  PrayTimeModel get nextPrayModel {
    final day = state.currentDayPrayDetailesModel;
    if (day.fajrTimeModel.isNextPray) return day.fajrTimeModel;
    if (day.sunTimeModel.isNextPray) return day.sunTimeModel;
    if (day.duhrTimeModel.isNextPray) return day.duhrTimeModel;
    if (day.asrTimeModel.isNextPray) return day.asrTimeModel;
    if (day.maghripTimeModel.isNextPray) return day.maghripTimeModel;
    return day.ishaTimeModel;
  }

  String getPrayTimeByType(PrayTimeType prayTimeType) {
    final day = state.currentDayPrayDetailesModel;
    switch (prayTimeType) {
      case PrayTimeType.fajr:
        return day.fajrTimeModel.time.timeToString;
      case PrayTimeType.sun:
        return day.sunTimeModel.time.timeToString;
      case PrayTimeType.duhr:
        return day.duhrTimeModel.time.timeToString;
      case PrayTimeType.asr:
        return day.asrTimeModel.time.timeToString;
      case PrayTimeType.maghrib:
        return day.maghripTimeModel.time.timeToString;
      case PrayTimeType.isha:
        return day.ishaTimeModel.time.timeToString;
      case PrayTimeType.none:
        return '00:00:00';
    }
  }

  Future<void> updateNextdayPrayerTimes() async {
    await _updatePrayerTimes(currentPageDate.add(const Duration(days: 1)));
  }

  Future<void> updatePreviosdayPrayerTimes() async {
    await _updatePrayerTimes(currentPageDate.subtract(const Duration(days: 1)));
  }

  Future<void> updateTodayPrayerTimes({bool forceRefreshLocation = false}) async {
    if (forceRefreshLocation) {
      locationDetector.clearCachedPosition();
    }
    await _updatePrayerTimes(DateTime.now());
  }

  Future<void> resyncTodayPrayerAlarms() async {
    final dayModel = state.currentDayPrayDetailesModel;
    if (dayModel.fajrTimeModel.time.hour == 0 && dayModel.fajrTimeModel.time.minute == 0) {
      return;
    }
    await notificationScheduler?.scheduleDailyPrayerAlarms(
      dayModel,
      enabledMap: _readAdhanEnabledMap(),
    );
  }

  Map<AlarmType, bool> _readAdhanEnabledMap() {
    final raw = localStorage?.read(AppStorageKeys.allAlarmParts);
    final map = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    bool isEnabled(AlarmType type) {
      final entry = map[type.name];
      if (entry is Map && entry['isActive'] is bool) {
        return entry['isActive'] as bool;
      }
      return true;
    }

    return {
      AlarmType.fajrAdhan: isEnabled(AlarmType.fajrAdhan),
      AlarmType.duhrAdhan: isEnabled(AlarmType.duhrAdhan),
      AlarmType.asrAdhan: isEnabled(AlarmType.asrAdhan),
      AlarmType.maghribAdhan: isEnabled(AlarmType.maghribAdhan),
      AlarmType.ishaAdhan: isEnabled(AlarmType.ishaAdhan),
    };
  }

  Future<void> _updatePrayerTimes(DateTime date) async {
    emit(state.copyWith(isLoading: true, errorMessage: ''));
    currentPageDate = date;

    Position? position;
    try {
      position = await locationDetector.currentPosition;
    } catch (_) {
      position = null;
    }

    if (position != null) {
      await _saveLastLocation(position.latitude, position.longitude);
    } else {
      final fallback = _loadSavedOrDefaultPosition();
      final offlineDay = PraiesInDayModel.fromOfflineCalculation(
        latitude: fallback.$1,
        longitude: fallback.$2,
        date: date,
        method: selectedMethod,
        madhab: selectedMadhab,
      );
      final dayModel = CurrentDayPrayDetailesModel.fromPraiesInDayModel(offlineDay);
      _markNextPrayer(dayModel, DateTime.now());
      emit(state.copyWith(
        isLoading: false,
        currentDayPrayDetailesModel: dayModel,
        errorMessage: fallback.$3
            ? ''
            : 'تعذّر تحديد الموقع الحالي؛ تم عرض مواقيت مكة المكرمة افتراضياً.',
      ));
      if (_isSameCalendarDay(date, DateTime.now())) {
        unawaited(notificationScheduler?.scheduleDailyPrayerAlarms(
          dayModel,
          enabledMap: _readAdhanEnabledMap(),
        ));
      }
      _startCountdownTimer();
      return;
    }

    final hasCustomSettings =
        localStorage?.hasData(AppStorageKeys.prayerCalculationMethod) == true ||
            localStorage?.hasData(AppStorageKeys.prayerMadhab) == true;

    if (hasCustomSettings) {
      final offlineDay = PraiesInDayModel.fromPositionOffline(
        position: position,
        date: date,
        method: selectedMethod,
        madhab: selectedMadhab,
      );
      final dayModel = CurrentDayPrayDetailesModel.fromPraiesInDayModel(offlineDay);
      _markNextPrayer(dayModel, DateTime.now());
      emit(state.copyWith(
        isLoading: false,
        currentDayPrayDetailesModel: dayModel,
        errorMessage: '',
      ));
      if (_isSameCalendarDay(date, DateTime.now())) {
        unawaited(notificationScheduler?.scheduleDailyPrayerAlarms(
          dayModel,
          enabledMap: _readAdhanEnabledMap(),
        ));
      }
      _startCountdownTimer();
      return;
    }

    final result = await getPrayTimeseCase.call(
      GetPrayTimeParams(position: position, date: date),
    );

    result.fold(
      (failure) {
        final offlineDay = PraiesInDayModel.fromPositionOffline(
          position: position!,
          date: date,
          method: selectedMethod,
          madhab: selectedMadhab,
        );
        final dayModel = CurrentDayPrayDetailesModel.fromPraiesInDayModel(offlineDay);
        _markNextPrayer(dayModel, DateTime.now());
        emit(state.copyWith(
          isLoading: false,
          currentDayPrayDetailesModel: dayModel,
          errorMessage: '',
        ));
        if (_isSameCalendarDay(date, DateTime.now())) {
          unawaited(notificationScheduler?.scheduleDailyPrayerAlarms(
            dayModel,
            enabledMap: _readAdhanEnabledMap(),
          ));
        }
      },
      (praiesInDayModel) {
        final dayModel = CurrentDayPrayDetailesModel.fromPraiesInDayModel(praiesInDayModel);
        _markNextPrayer(dayModel, DateTime.now());
        emit(state.copyWith(
          isLoading: false,
          currentDayPrayDetailesModel: dayModel,
          errorMessage: '',
        ));
        if (_isSameCalendarDay(date, DateTime.now())) {
          unawaited(notificationScheduler?.scheduleDailyPrayerAlarms(
            dayModel,
            enabledMap: _readAdhanEnabledMap(),
          ));
        }
      },
    );

    _startCountdownTimer();
  }

  void _startCountdownTimer() {
    _countdownTimer?.cancel();
    _tickCountdown();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) _tickCountdown();
    });
  }

  void _tickCountdown() {
    final dayModel = state.currentDayPrayDetailesModel;
    final next = nextPrayModel;
    if (next.prayTimeType == PrayTimeType.none) {
      emit(state.copyWith(timeLeftToNextPrayTime: '00:00:00'));
      return;
    }

    final now = DateTime.now();
    var target = DateTime(now.year, now.month, now.day, next.time.hour, next.time.minute);
    if (!target.isAfter(now)) {
      if (next.prayTimeType == PrayTimeType.fajr) {
        target = target.add(const Duration(days: 1));
      } else {
        _markNextPrayer(dayModel, now);
        final refreshed = nextPrayModel;
        target = DateTime(
          now.year,
          now.month,
          now.day,
          refreshed.time.hour,
          refreshed.time.minute,
        );
        if (!target.isAfter(now)) {
          target = target.add(const Duration(days: 1));
        }
      }
    }

    final diff = target.difference(now);
    final totalSeconds = diff.inSeconds < 0 ? 0 : diff.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final formatted = '${hours.formated2}:${minutes.formated2}:${seconds.formated2}';
    emit(state.copyWith(timeLeftToNextPrayTime: formatted));
  }

  void _markNextPrayer(CurrentDayPrayDetailesModel day, DateTime now) {
    final ordered = [
      day.fajrTimeModel,
      day.sunTimeModel,
      day.duhrTimeModel,
      day.asrTimeModel,
      day.maghripTimeModel,
      day.ishaTimeModel,
    ];
    for (final item in ordered) {
      item.isNextPray = false;
    }

    for (final item in ordered) {
      final prayerDateTime = DateTime(
        now.year,
        now.month,
        now.day,
        item.time.hour,
        item.time.minute,
      );
      if (prayerDateTime.isAfter(now)) {
        item.isNextPray = true;
        return;
      }
    }

    day.fajrTimeModel.isNextPray = true;
  }

  Future<void> _saveLastLocation(double lat, double lng) async {
    await localStorage?.write(AppStorageKeys.lastKnownLatitude, lat);
    await localStorage?.write(AppStorageKeys.lastKnownLongitude, lng);
  }

  (double, double, bool) _loadSavedOrDefaultPosition() {
    final savedLat = localStorage?.read<double>(AppStorageKeys.lastKnownLatitude);
    final savedLng = localStorage?.read<double>(AppStorageKeys.lastKnownLongitude);
    if (savedLat != null && savedLng != null) {
      return (savedLat, savedLng, true);
    }
    return (_defaultMakkahLat, _defaultMakkahLng, false);
  }

  bool _isSameCalendarDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Future<void> close() {
    _countdownTimer?.cancel();
    return super.close();
  }
}
