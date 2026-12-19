import 'package:adhan/adhan.dart';
import 'package:geolocator/geolocator.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import '../../../../core/packages/app_internet_connection/app_internet_connection.dart';
import '../../../../core/utils/api/adhan/adhan.dart';
import '../../../../core/utils/api/consumer/api_consumer.dart';
import '../models/praies_in_day_model.dart';

abstract class IGetPrayTimeDataSource {
  Future<PraiesInDayModel> getPrayTime(
    Position position,
    DateTime date, {
    CalculationMethod method = CalculationMethod.muslim_world_league,
    Madhab madhab = Madhab.shafi,
  });
}

class GetPrayTimeDataSource implements IGetPrayTimeDataSource {
  final ApiConsumer apiConsumer;
  final IAppInternetConnection appInternetConnection;

  GetPrayTimeDataSource({
    required this.appInternetConnection,
    required this.apiConsumer,
  });

  @override
  Future<PraiesInDayModel> getPrayTime(
    Position position,
    DateTime date, {
    CalculationMethod method = CalculationMethod.muslim_world_league,
    Madhab madhab = Madhab.shafi,
  }) async {
    try {
      final connectivity = await appInternetConnection.checkAppConnectivity();
      if (connectivity != AppConnectivityResult.none) {
        final apiUrl = AdhanApi.timings(
          position: position,
          date: date,
          method: method,
          madhab: madhab,
        );
        final json = await apiConsumer.get(apiUrl, convertToJson: true);
        if (json is Map && json['data'] != null) {
          return PraiesInDayModel.fromJson(Map<String, dynamic>.from(json));
        }
      }
    } catch (_) {
      // Fallback transparently to pure offline astronomical calculation
    }

    return PraiesInDayModel.fromPositionOffline(
      position: position,
      date: date,
      method: method,
      madhab: madhab,
    );
  }
}
