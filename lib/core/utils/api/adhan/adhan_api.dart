import 'package:adhan/adhan.dart';
import 'package:geolocator/geolocator.dart';

class AdhanApi {
  AdhanApi._();

  static const String _baseUrl = 'https://api.aladhan.com/v1/';

  /// Maps `adhan` CalculationMethod to official AlAdhan REST API method IDs.
  static int apiMethodId(CalculationMethod method) {
    switch (method) {
      case CalculationMethod.karachi:
        return 1;
      case CalculationMethod.north_america:
        return 2;
      case CalculationMethod.muslim_world_league:
        return 3;
      case CalculationMethod.umm_al_qura:
        return 4;
      case CalculationMethod.egyptian:
        return 5;
      case CalculationMethod.qatar:
        return 10;
      case CalculationMethod.singapore:
        return 11;
      case CalculationMethod.turkey:
        return 13;
      case CalculationMethod.kuwait:
        return 9;
      case CalculationMethod.dubai:
        return 16;
      default:
        return 3;
    }
  }

  /// AlAdhan API school parameter: 0 = Shafi/Standard, 1 = Hanafi.
  static int apiSchoolId(Madhab madhab) => madhab == Madhab.hanafi ? 1 : 0;

  static String timings({
    required Position position,
    required DateTime date,
    CalculationMethod method = CalculationMethod.muslim_world_league,
    Madhab madhab = Madhab.shafi,
  }) {
    final methodId = apiMethodId(method);
    final schoolId = apiSchoolId(madhab);
    return '${_baseUrl}timings/${date.day}-${date.month}-${date.year}'
        '?latitude=${position.latitude}&longitude=${position.longitude}'
        '&method=$methodId&school=$schoolId';
  }

  /// Fetches an entire calendar month of prayer timings in a single HTTP request
  /// for industry-standard 30-day offline reliability.
  static String monthlyCalendar({
    required double latitude,
    required double longitude,
    required int year,
    required int month,
    CalculationMethod method = CalculationMethod.muslim_world_league,
    Madhab madhab = Madhab.shafi,
  }) {
    final methodId = apiMethodId(method);
    final schoolId = apiSchoolId(madhab);
    return '${_baseUrl}calendar/$year/$month'
        '?latitude=$latitude&longitude=$longitude'
        '&method=$methodId&school=$schoolId';
  }
}
