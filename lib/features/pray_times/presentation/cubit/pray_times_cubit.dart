import 'dart:async';

import 'package:adhan/adhan.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/packages/local_storage/local_storage.dart';
import 'package:zad_almumin/core/services/notification_scheduler.dart';
import 'package:zad_almumin/core/services/offline_prayer_calendar_builder.dart';
import 'package:zad_almumin/core/services/prayer_bar_helper.dart';
import 'package:zad_almumin/core/utils/api/consumer/api_consumer.dart';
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
  static const String fallbackMakkahErrorKey = 'prayerLocationFallbackMakkah';
  static const double _defaultMakkahLat = 21.4225;
  static const double _defaultMakkahLng = 39.8262;

  final ILocationDetector locationDetector;
  final GetPrayTimeUseCase getPrayTimeseCase;
  final ILocalStorage? localStorage;
  final INotificationScheduler? notificationScheduler;
  final ApiConsumer? apiConsumer;

  DateTime currentPageDate = DateTime.now();
  Timer? _countdownTimer;

  PrayTimesCubit({
    required this.locationDetector,
    required this.getPrayTimeseCase,
    this.localStorage,
    this.notificationScheduler,
    this.apiConsumer,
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

  static const int minPrayerMinuteOffset = -5;
  static const int maxPrayerMinuteOffset = 5;

  Map<PrayTimeType, int> get prayerMinuteOffsets {
    final raw = localStorage?.read(AppStorageKeys.prayerMinuteOffsets);
    final map = raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
    int readOffset(PrayTimeType type) {
      final value = map[type.name];
      if (value is num) {
        return value.toInt().clamp(minPrayerMinuteOffset, maxPrayerMinuteOffset);
      }
      return 0;
    }

    return {
      PrayTimeType.fajr: readOffset(PrayTimeType.fajr),
      PrayTimeType.duhr: readOffset(PrayTimeType.duhr),
      PrayTimeType.asr: readOffset(PrayTimeType.asr),
      PrayTimeType.maghrib: readOffset(PrayTimeType.maghrib),
      PrayTimeType.isha: readOffset(PrayTimeType.isha),
    };
  }

  bool get hasAnyPrayerMinuteOffset =>
      prayerMinuteOffsets.values.any((offset) => offset != 0);

  Future<void> updatePrayerMinuteOffsets(Map<PrayTimeType, int> offsets) async {
    final serialized = <String, int>{
      for (final entry in offsets.entries)
        entry.key.name: entry.value.clamp(minPrayerMinuteOffset, maxPrayerMinuteOffset),
    };
    await localStorage?.write(AppStorageKeys.prayerMinuteOffsets, serialized);
    await _updatePrayerTimes(currentPageDate);
  }

  PraiesInDayModel _applySavedOffsets(PraiesInDayModel raw) {
    final offsets = prayerMinuteOffsets;
    return raw.withMinuteOffsets(
      fajrOffset: offsets[PrayTimeType.fajr] ?? 0,
      duhrOffset: offsets[PrayTimeType.duhr] ?? 0,
      asrOffset: offsets[PrayTimeType.asr] ?? 0,
      maghribOffset: offsets[PrayTimeType.maghrib] ?? 0,
      ishaOffset: offsets[PrayTimeType.isha] ?? 0,
    );
  }

  Future<void> updateCalculationSettings({
    CalculationMethod? method,
    Madhab? madhab,
    Map<PrayTimeType, int>? minuteOffsets,
  }) async {
    if (method != null) {
      await localStorage?.write(AppStorageKeys.prayerCalculationMethod, method.name);
    }
    if (madhab != null) {
      await localStorage?.write(AppStorageKeys.prayerMadhab, madhab.name);
    }
    if (minuteOffsets != null) {
      final serialized = <String, int>{
        for (final entry in minuteOffsets.entries)
          entry.key.name: entry.value.clamp(minPrayerMinuteOffset, maxPrayerMinuteOffset),
      };
      await localStorage?.write(AppStorageKeys.prayerMinuteOffsets, serialized);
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
    await _updatePrayerTimes(DateTime.now(), forceApiCalendarRefresh: forceRefreshLocation);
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
    await PrayerBarHelper.syncPrayerBar(dayModel);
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
      AlarmType.morningAzkar: isEnabled(AlarmType.morningAzkar),
      AlarmType.eveningAzkar: isEnabled(AlarmType.eveningAzkar),
    };
  }

  Future<void> _updatePrayerTimes(
    DateTime date, {
    bool forceApiCalendarRefresh = false,
  }) async {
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
      final metaKey = OfflinePrayerCalendarBuilder.buildMetaKey(
        latitude: fallback.$1,
        longitude: fallback.$2,
        method: selectedMethod,
        madhab: selectedMadhab,
      );
      final cachedOrOffline = OfflinePrayerCalendarBuilder.readCachedDay(
            storage: localStorage,
            metaKey: metaKey,
            date: date,
            minuteOffsets: prayerMinuteOffsets,
          ) ??
          _applySavedOffsets(
            PraiesInDayModel.fromOfflineCalculation(
              latitude: fallback.$1,
              longitude: fallback.$2,
              date: date,
              method: selectedMethod,
              madhab: selectedMadhab,
            ),
          );
      final dayModel = CurrentDayPrayDetailesModel.fromPraiesInDayModel(cachedOrOffline);
      _markNextPrayer(dayModel, DateTime.now());
      emit(state.copyWith(
        isLoading: false,
        currentDayPrayDetailesModel: dayModel,
        errorMessage: fallback.$3 ? '' : fallbackMakkahErrorKey,
      ));
      if (_isSameCalendarDay(date, DateTime.now())) {
        unawaited(_syncTodayAnd30DayOffline(
          dayModel: dayModel,
          latitude: fallback.$1,
          longitude: fallback.$2,
          forceApiCalendarRefresh: forceApiCalendarRefresh,
        ));
      }
      _startCountdownTimer();
      return;
    }

    final result = await getPrayTimeseCase.call(
      GetPrayTimeParams(
        position: position,
        date: date,
        method: selectedMethod,
        madhab: selectedMadhab,
      ),
    );

    result.fold(
      (failure) {
        final metaKey = OfflinePrayerCalendarBuilder.buildMetaKey(
          latitude: position!.latitude,
          longitude: position.longitude,
          method: selectedMethod,
          madhab: selectedMadhab,
        );
        final cachedOrOffline = OfflinePrayerCalendarBuilder.readCachedDay(
              storage: localStorage,
              metaKey: metaKey,
              date: date,
              minuteOffsets: prayerMinuteOffsets,
            ) ??
            _applySavedOffsets(
              PraiesInDayModel.fromPositionOffline(
                position: position,
                date: date,
                method: selectedMethod,
                madhab: selectedMadhab,
              ),
            );
        final dayModel = CurrentDayPrayDetailesModel.fromPraiesInDayModel(cachedOrOffline);
        _markNextPrayer(dayModel, DateTime.now());
        emit(state.copyWith(
          isLoading: false,
          currentDayPrayDetailesModel: dayModel,
          errorMessage: '',
        ));
        if (_isSameCalendarDay(date, DateTime.now())) {
          unawaited(_syncTodayAnd30DayOffline(
            dayModel: dayModel,
            latitude: position.latitude,
            longitude: position.longitude,
            forceApiCalendarRefresh: forceApiCalendarRefresh,
          ));
        }
      },
      (praiesInDayModel) {
        final adjusted = _applySavedOffsets(praiesInDayModel);
        final dayModel = CurrentDayPrayDetailesModel.fromPraiesInDayModel(adjusted);
        _markNextPrayer(dayModel, DateTime.now());
        emit(state.copyWith(
          isLoading: false,
          currentDayPrayDetailesModel: dayModel,
          errorMessage: '',
        ));
        if (_isSameCalendarDay(date, DateTime.now())) {
          unawaited(_syncTodayAnd30DayOffline(
            dayModel: dayModel,
            latitude: position!.latitude,
            longitude: position.longitude,
            forceApiCalendarRefresh: forceApiCalendarRefresh,
          ));
        }
      },
    );

    _startCountdownTimer();
  }

  /// Syncs today's prayer bar + a full 30-day rolling offline schedule into
  /// native Android storage first, then schedules exact daily Adhan & Auto-Mute
  /// alarms, and refreshes the 30-day API calendar in the background when online.
  Future<void> _syncTodayAnd30DayOffline({
    required CurrentDayPrayDetailesModel dayModel,
    required double latitude,
    required double longitude,
    required bool forceApiCalendarRefresh,
  }) async {
    final today = DateTime.now();
    final method = selectedMethod;
    final madhab = selectedMadhab;
    final offsets = prayerMinuteOffsets;
    final metaKey = OfflinePrayerCalendarBuilder.buildMetaKey(
      latitude: latitude,
      longitude: longitude,
      method: method,
      madhab: madhab,
    );

    // 1. Immediately push a complete 30-day rolling calendar (cached API + offline math)
    final cachedRaw = OfflinePrayerCalendarBuilder.readCachedRawDays(localStorage, metaKey);
    final immediate30Days = OfflinePrayerCalendarBuilder.buildRolling30DayCalendar(
      latitude: latitude,
      longitude: longitude,
      startDate: today,
      method: method,
      madhab: madhab,
      minuteOffsets: offsets,
      preferredRawDays: cachedRaw,
    );
    await PrayerBarHelper.sync30DayOfflineCalendar(immediate30Days);
    await PrayerBarHelper.syncPrayerBar(dayModel);
    await notificationScheduler?.scheduleDailyPrayerAlarms(
      dayModel,
      enabledMap: _readAdhanEnabledMap(),
    );

    // 2. When online and cache doesn't already have >=14 days coverage (or user tapped refresh),
    // fetch the full monthly calendar in 1–2 lightweight HTTP calls and re-sync exact API days.
    final consumer = apiConsumer;
    if (consumer == null) return;
    final alreadyFresh = !forceApiCalendarRefresh &&
        OfflinePrayerCalendarBuilder.hasFreshApiCoverage(
          storage: localStorage,
          metaKey: metaKey,
          startDate: today,
        );
    if (alreadyFresh) return;

    final freshApiRaw = await OfflinePrayerCalendarBuilder.fetchAndCacheMonthlyApiDays(
      apiConsumer: consumer,
      storage: localStorage,
      latitude: latitude,
      longitude: longitude,
      startDate: today,
      method: method,
      madhab: madhab,
    );
    if (freshApiRaw.isEmpty) return;

    final updated30Days = OfflinePrayerCalendarBuilder.buildRolling30DayCalendar(
      latitude: latitude,
      longitude: longitude,
      startDate: today,
      method: method,
      madhab: madhab,
      minuteOffsets: offsets,
      preferredRawDays: freshApiRaw,
    );
    await PrayerBarHelper.sync30DayOfflineCalendar(updated30Days);
    await notificationScheduler?.scheduleDailyPrayerAlarms(
      dayModel,
      enabledMap: _readAdhanEnabledMap(),
    );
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
