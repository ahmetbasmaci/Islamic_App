import 'package:connectivity_plus/connectivity_plus.dart';

import '../../utils/enums/enums.dart';

abstract class IAppInternetConnection {
  Future<AppConnectivityResult> checkAppConnectivity();
}

class AppInternetConnection implements IAppInternetConnection {
  @override
  Future<AppConnectivityResult> checkAppConnectivity() async {
    final Connectivity connectivity = Connectivity();
    final List<ConnectivityResult> results = await connectivity.checkConnectivity();

    if (results.isEmpty || results.every((r) => r == ConnectivityResult.none)) {
      return AppConnectivityResult.none;
    }

    final primary = results.firstWhere(
      (r) => r != ConnectivityResult.none,
      orElse: () => ConnectivityResult.none,
    );

    return AppConnectivityResult.values.firstWhere(
      (element) => element.name == primary.name,
      orElse: () => AppConnectivityResult.other,
    );
  }
}
