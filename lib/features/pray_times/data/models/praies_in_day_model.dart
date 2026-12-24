import 'package:adhan/adhan.dart';
import 'package:geolocator/geolocator.dart';

class PraiesInDayModel {
  final String gregorianDate;
  final String hijriDate;
  final String fajrTime;
  final String sunTime;
  final String duhrTime;
  final String asrTime;
  final String maghribTime;
  final String ishaTime;
  final String dayName;

  PraiesInDayModel({
    required this.gregorianDate,
    required this.hijriDate,
    required this.fajrTime,
    required this.sunTime,
    required this.duhrTime,
    required this.asrTime,
    required this.maghribTime,
    required this.ishaTime,
    required this.dayName,
  });

  factory PraiesInDayModel.fromJson(Map<String, dynamic> json) {
    final dayData = Map<String, dynamic>.from(json['data'] as Map);
    return PraiesInDayModel.fromAlAdhanDayMap(dayData);
  }

  factory PraiesInDayModel.fromAlAdhanDayMap(Map<String, dynamic> dayData) {
    final dayDataDate = dayData['date'];
    final dayDataTimings = dayData['timings'];
    return PraiesInDayModel(
      gregorianDate: dayDataDate['gregorian']['date'],
      hijriDate: dayDataDate['hijri']['date'],
      // Fixed: previously read 'Imsak' instead of 'Fajr'
      fajrTime: _stripTimezone(dayDataTimings['Fajr'] ?? dayDataTimings['Imsak']),
      sunTime: _stripTimezone(dayDataTimings['Sunrise']),
      duhrTime: _stripTimezone(dayDataTimings['Dhuhr']),
      asrTime: _stripTimezone(dayDataTimings['Asr']),
      maghribTime: _stripTimezone(dayDataTimings['Maghrib']),
      ishaTime: _stripTimezone(dayDataTimings['Isha']),
      dayName: dayDataDate['gregorian']['weekday']['en'],
    );
  }

  Map<String, dynamic> toCacheMap() => {
        'gregorianDate': gregorianDate,
        'hijriDate': hijriDate,
        'fajrTime': fajrTime,
        'sunTime': sunTime,
        'duhrTime': duhrTime,
        'asrTime': asrTime,
        'maghribTime': maghribTime,
        'ishaTime': ishaTime,
        'dayName': dayName,
      };

  factory PraiesInDayModel.fromCacheMap(Map<dynamic, dynamic> map) {
    return PraiesInDayModel(
      gregorianDate: map['gregorianDate']?.toString() ?? '',
      hijriDate: map['hijriDate']?.toString() ?? '',
      fajrTime: map['fajrTime']?.toString() ?? '05:00',
      sunTime: map['sunTime']?.toString() ?? '06:30',
      duhrTime: map['duhrTime']?.toString() ?? '12:15',
      asrTime: map['asrTime']?.toString() ?? '15:30',
      maghribTime: map['maghribTime']?.toString() ?? '18:00',
      ishaTime: map['ishaTime']?.toString() ?? '19:30',
      dayName: map['dayName']?.toString() ?? '',
    );
  }

  /// Pure offline astronomical prayer times calculation using `adhan`.
  factory PraiesInDayModel.fromOfflineCalculation({
    required double latitude,
    required double longitude,
    required DateTime date,
    CalculationMethod method = CalculationMethod.muslim_world_league,
    Madhab madhab = Madhab.shafi,
  }) {
    final coords = Coordinates(latitude, longitude);
    final params = method.getParameters()..madhab = madhab;
    final dateComponents = DateComponents(date.year, date.month, date.day);
    final prayerTimes = PrayerTimes(coords, dateComponents, params);

    String fmt(DateTime dt) {
      final local = dt.toLocal();
      return '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    }

    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    return PraiesInDayModel(
      gregorianDate:
          '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}',
      hijriDate: _approximateHijriDate(date),
      fajrTime: fmt(prayerTimes.fajr),
      sunTime: fmt(prayerTimes.sunrise),
      duhrTime: fmt(prayerTimes.dhuhr),
      asrTime: fmt(prayerTimes.asr),
      maghribTime: fmt(prayerTimes.maghrib),
      ishaTime: fmt(prayerTimes.isha),
      dayName: weekdays[(date.weekday - 1).clamp(0, 6)],
    );
  }

  factory PraiesInDayModel.fromPositionOffline({
    required Position position,
    required DateTime date,
    CalculationMethod method = CalculationMethod.muslim_world_league,
    Madhab madhab = Madhab.shafi,
  }) {
    return PraiesInDayModel.fromOfflineCalculation(
      latitude: position.latitude,
      longitude: position.longitude,
      date: date,
      method: method,
      madhab: madhab,
    );
  }

  /// Returns a copy with per-prayer manual minute adjustments (e.g. -5..+5 min).
  PraiesInDayModel withMinuteOffsets({
    int fajrOffset = 0,
    int duhrOffset = 0,
    int asrOffset = 0,
    int maghribOffset = 0,
    int ishaOffset = 0,
  }) {
    if (fajrOffset == 0 &&
        duhrOffset == 0 &&
        asrOffset == 0 &&
        maghribOffset == 0 &&
        ishaOffset == 0) {
      return this;
    }
    return PraiesInDayModel(
      gregorianDate: gregorianDate,
      hijriDate: hijriDate,
      fajrTime: _shiftTime(fajrTime, fajrOffset),
      sunTime: sunTime,
      duhrTime: _shiftTime(duhrTime, duhrOffset),
      asrTime: _shiftTime(asrTime, asrOffset),
      maghribTime: _shiftTime(maghribTime, maghribOffset),
      ishaTime: _shiftTime(ishaTime, ishaOffset),
      dayName: dayName,
    );
  }

  static String _shiftTime(String hhmm, int deltaMinutes) {
    if (deltaMinutes == 0) return hhmm;
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return hhmm;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return hhmm;
    final total = ((h * 60 + m + deltaMinutes) % 1440 + 1440) % 1440;
    final newH = (total ~/ 60).toString().padLeft(2, '0');
    final newM = (total % 60).toString().padLeft(2, '0');
    return '$newH:$newM';
  }

  static String _stripTimezone(dynamic raw) {
    final s = raw?.toString() ?? '00:00';
    return s.split(' ').first;
  }

  /// Kuwaity tabular Hijri approximation for offline display.
  static String _approximateHijriDate(DateTime g) {
    final jd = ((1461 * (g.year + 4800 + ((g.month - 14) ~/ 12))) ~/ 4) +
        ((367 * (g.month - 2 - 12 * ((g.month - 14) ~/ 12))) ~/ 12) -
        ((3 * ((g.year + 4900 + ((g.month - 14) ~/ 12)) ~/ 100)) ~/ 4) +
        g.day -
        32075;
    int l = jd - 1948440 + 10632;
    final n = (l - 1) ~/ 10631;
    l = l - 10631 * n + 354;
    final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
        (l ~/ 5670) * ((43 * l) ~/ 15238);
    l = l - ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) - (j ~/ 16) * ((15238 * j) ~/ 43) + 29;
    final month = (24 * l) ~/ 709;
    final day = l - (709 * month) ~/ 24;
    final year = 30 * n + j - 30;
    return '${day.toString().padLeft(2, '0')}-${month.toString().padLeft(2, '0')}-$year';
  }
}
