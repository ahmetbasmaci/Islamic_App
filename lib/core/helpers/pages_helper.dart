import '../packages/local_storage/local_storage.dart';
import '../utils/app_router.dart';
import '../utils/resources/app_storage_keys.dart';

class PagesHelper {
  PagesHelper._();
  static final ILocalStorage _localStorage = LocalStorage();

  /// Opens onboarding on very first launch, then defaults directly to Quran (Mushaf).
  static AppRoutes get getPagePath {
    if (_isFirstTime) return AppRoutes.onboarding;
    return AppRoutes.quran;
  }

  /// Persists last opened page id when needed.
  static void setLastOpendPageId(AppRoutes route) =>
      _localStorage.write(AppStorageKeys.lastOpendPagePath, route.path);

  static bool get _isFirstTime {
    final bool isFirstTime = _localStorage.read<bool>(AppStorageKeys.isFirstTime) ?? true;
    if (isFirstTime) {
      _localStorage.write(AppStorageKeys.isFirstTime, false);
    }
    return isFirstTime;
  }
}
