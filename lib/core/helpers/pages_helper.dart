import '../packages/local_storage/local_storage.dart';
import '../utils/app_router.dart';
import '../utils/resources/app_storage_keys.dart';

class PagesHelper {
  PagesHelper._();
  static final ILocalStorage _localStorage = LocalStorage();

  /// Always opens directly into the Holy Quran (Mushaf) as the primary landing screen.
  static AppRoutes get getPagePath => AppRoutes.quran;

  /// Persists last opened page id when needed.
  static void setLastOpendPageId(AppRoutes route) =>
      _localStorage.write(AppStorageKeys.lastOpendPagePath, route.path);
}
