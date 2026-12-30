import 'dart:async';

import 'package:adhan/adhan.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/packages/local_storage/local_storage.dart';
import 'package:zad_almumin/core/services/ios_widget_bridge.dart';
import 'package:zad_almumin/core/services/notification_scheduler.dart';
import 'package:zad_almumin/core/services/offline_cities_catalog.dart';
import 'package:zad_almumin/core/services/offline_prayer_calendar_builder.dart';
import 'package:zad_almumin/core/services/prayer_bar_helper.dart';
import 'package:zad_almumin/core/utils/api/consumer/api_consumer.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';
import 'package:zad_almumin/features/khatmah/domain/entities/khatmah_plan.dart';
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

  OfflineCity? get selectedManualCity {
    final raw = localStorage?.read(AppStorageKeys.manualPrayerCity);
    if (raw is Map) {
      final city = OfflineCity.fromJson(raw);
      if (city.id.isNotEmpty) return city;
    }
    return null;
  }

  Future<void> setManualCity(
    OfflineCity? city, {
    bool applyRecommendedMethod = true,
  }) async {
    if (city == null) {
      await localStorage?.write(AppStorageKeys.manualPrayerCity, null);
      locationDetector.clearCachedPosition();
    } else {
      await localStorage?.write(AppStorageKeys.manualPrayerCity, city.toJson());
      await _saveLastLocation(city.latitude, city.longitude);
      if (applyRecommendedMethod) {
        await localStorage?.write(
          AppStorageKeys.prayerCalculationMethod,
          city.recommendedMethod.name,
        );
      }
    }
    await _updatePrayerTimes(currentPageDate);
  }

  CalculationMethod get selectedMethod {
    final saved =
        localStorage?.read<String>(AppStorageKeys.prayerCalculationMethod);
    if (saved == null || saved.isEmpty) {
      return CalculationMethod.muslim_world_league;
    }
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
    final map =
        raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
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
        entry.key.name:
            entry.value.clamp(minPrayerMinuteOffset, maxPrayerMinuteOffset),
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
      await localStorage?.write(
          AppStorageKeys.prayerCalculationMethod, method.name);
    }
    if (madhab != null) {
      await localStorage?.write(AppStorageKeys.prayerMadhab, madhab.name);
    }
    if (minuteOffsets != null) {
      final serialized = <String, int>{
        for (final entry in minuteOffsets.entries)
          entry.key.name:
              entry.value.clamp(minPrayerMinuteOffset, maxPrayerMinuteOffset),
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

  Future<void> updateTodayPrayerTimes(
      {bool forceRefreshLocation = false}) async {
    if (forceRefreshLocation && selectedManualCity == null) {
      locationDetector.clearCachedPosition();
    }
    await _updatePrayerTimes(DateTime.now());
  }

  Future<void> resyncTodayPrayerAlarms() async {
    final dayModel = state.currentDayPrayDetailesModel;
    if (dayModel.fajrTimeModel.time.hour == 0 &&
        dayModel.fajrTimeModel.time.minute == 0) {
      return;
    }
    await notificationScheduler?.scheduleDailyPrayerAlarms(
      dayModel,
      enabledMap: _readAdhanEnabledMap(),
    );
    final locale = localStorage?.read<String>(AppStorageKeys.locale) ?? 'ar';
    final khatmahSnap = _readKhatmahWidgetSnapshot();
    await PrayerBarHelper.syncPrayerBar(dayModel);
    await IosWidgetBridge.syncPrayerSnapshot(
      dayModel: dayModel,
      localeCode: locale,
      nextPrayerName: nextPrayModel.prayTimeType.name,
      cityLabel: selectedManualCity?.localizedName(locale),
      khatmahPercent: khatmahSnap.$1,
      khatmahNextPage: khatmahSnap.$2,
    );
  }

  (int?, int?) _readKhatmahWidgetSnapshot() {
    try {
      final raw = localStorage?.read(AppStorageKeys.khatmahPlan);
      if (raw is Map) {
        final plan = KhatmahPlan.fromJson(Map<String, dynamic>.from(raw));
        if (plan.isActive) {
          return ((plan.progressPercent * 100).round(), plan.nextPageToRead);
        }
      }
    } catch (_) {}
    return (null, null);
  }

  Map<AlarmType, bool> _readAdhanEnabledMap() {
    final raw = localStorage?.read(AppStorageKeys.allAlarmParts);
    final map =
        raw is Map ? Map<String, dynamic>.from(raw) : <String, dynamic>{};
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

  /// Calculates prayer times **100% locally on-device** using the `adhan`
  /// astronomical library — zero GPS coordinates leave the user's phone,
  /// matching `PRIVACY_POLICY.md` and `PrivacyInfo.xcprivacy` strictly.
  Future<void> _updatePrayerTimes(DateTime date) async {
    emit(state.copyWith(isLoading: true, errorMessage: ''));
    currentPageDate = date;

    double lat;
    double lng;
    bool hasRealLocation = true;

    final manualCity = selectedManualCity;
    if (manualCity != null) {
      lat = manualCity.latitude;
      lng = manualCity.longitude;
    } else {
      Position? position;
      try {
        position = await locationDetector.currentPosition;
      } catch (_) {
        position = null;
      }

      if (position != null) {
        lat = position.latitude;
        lng = position.longitude;
        await _saveLastLocation(lat, lng);
      } else {
        final fallback = _loadSavedOrDefaultPosition();
        lat = fallback.$1;
        lng = fallback.$2;
        hasRealLocation = fallback.$3;
      }
    }

    final rawModel = PraiesInDayModel.fromOfflineCalculation(
      latitude: lat,
      longitude: lng,
      date: date,
      method: selectedMethod,
      madhab: selectedMadhab,
    );
    final adjusted = _applySavedOffsets(rawModel);
    final dayModel = CurrentDayPrayDetailesModel.fromPraiesInDayModel(adjusted);
    _markNextPrayer(dayModel, DateTime.now());

    emit(state.copyWith(
      isLoading: false,
      currentDayPrayDetailesModel: dayModel,
      errorMessage: hasRealLocation ? '' : fallbackMakkahErrorKey,
    ));

    if (_isSameCalendarDay(date, DateTime.now())) {
      unawaited(_syncTodayAnd30DayOffline(
        dayModel: dayModel,
        latitude: lat,
        longitude: lng,
      ));
    }

    _startCountdownTimer();
  }

  /// Builds and persists a complete 30-day rolling on-device prayer calendar
  /// into native Android storage, refreshes the notification-shade bar, home
  /// widgets (Android & iOS), and schedules exact daily Adhan & Auto-Mute alarms.
  Future<void> _syncTodayAnd30DayOffline({
    required CurrentDayPrayDetailesModel dayModel,
    required double latitude,
    required double longitude,
  }) async {
    final today = DateTime.now();
    final locale = localStorage?.read<String>(AppStorageKeys.locale) ?? 'ar';
    final calendar30Days = OfflinePrayerCalendarBuilder.buildRolling30DayCalendar(
      latitude: latitude,
      longitude: longitude,
      startDate: today,
      method: selectedMethod,
      madhab: selectedMadhab,
      minuteOffsets: prayerMinuteOffsets,
    );
    await PrayerBarHelper.sync30DayOfflineCalendar(
      calendar30Days,
      localeCode: locale,
    );
    await PrayerBarHelper.syncPrayerBar(dayModel, localeCode: locale);
    final khatmahSnap = _readKhatmahWidgetSnapshot();
    await IosWidgetBridge.syncPrayerSnapshot(
      dayModel: dayModel,
      localeCode: locale,
      nextPrayerName: nextPrayModel.prayTimeType.name,
      cityLabel: selectedManualCity?.localizedName(locale),
      khatmahPercent: khatmahSnap.$1,
      khatmahNextPage: khatmahSnap.$2,
    );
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
    var target =
        DateTime(now.year, now.month, now.day, next.time.hour, next.time.minute);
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
    final savedLng =
        localStorage?.read<double>(AppStorageKeys.lastKnownLongitude);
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
