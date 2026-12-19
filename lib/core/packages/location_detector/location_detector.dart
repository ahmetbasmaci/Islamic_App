import 'package:geolocator/geolocator.dart';
import '../../helpers/dialogs_helper.dart';

class LocationPermissionStatus {
  const LocationPermissionStatus({
    required this.serviceEnabled,
    required this.permissionGranted,
    required this.deniedForever,
  });

  final bool serviceEnabled;
  final bool permissionGranted;
  final bool deniedForever;

  bool get isReady => serviceEnabled && permissionGranted;
}

abstract class ILocationDetector {
  Future<Position?> get currentPosition;
  Future<LocationPermissionStatus> checkPermissionStatus();
  Future<LocationPermissionStatus> requestPermissionOrOpenSettings();
  void clearCachedPosition();
}

class LocationDetector implements ILocationDetector {
  Position? _currentPosition;

  @override
  void clearCachedPosition() {
    _currentPosition = null;
  }

  @override
  Future<LocationPermissionStatus> checkPermissionStatus() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    final permission = await Geolocator.checkPermission();
    final granted = permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
    return LocationPermissionStatus(
      serviceEnabled: serviceEnabled,
      permissionGranted: granted,
      deniedForever: permission == LocationPermission.deniedForever,
    );
  }

  @override
  Future<LocationPermissionStatus> requestPermissionOrOpenSettings() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      return checkPermissionStatus();
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
    }

    clearCachedPosition();
    return checkPermissionStatus();
  }

  @override
  Future<Position?> get currentPosition async {
    if (_currentPosition != null) return _currentPosition;

    _currentPosition = await _determinePosition();
    return _currentPosition;
  }

  Future<Position?> _determinePosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      final userOk = await DialogsHelper.showAllowAppToUseLocationDialog();
      if (userOk) {
        permission = await Geolocator.requestPermission();
      }
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

    return Geolocator.getCurrentPosition();
  }
}
