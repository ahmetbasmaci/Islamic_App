import 'package:zad_almumin/core/packages/local_storage/local_storage.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';

import '../../domain/entities/khatmah_plan.dart';

abstract class IKhatmahLocalDataSource {
  KhatmahPlan loadPlan();
  Future<void> savePlan(KhatmahPlan plan);
}

class KhatmahLocalDataSource implements IKhatmahLocalDataSource {
  final ILocalStorage _localStorage;

  KhatmahLocalDataSource({required ILocalStorage localStorage})
      : _localStorage = localStorage;

  @override
  KhatmahPlan loadPlan() {
    final raw = _localStorage.read<Map<dynamic, dynamic>>(AppStorageKeys.khatmahPlan);
    if (raw == null) return KhatmahPlan.empty();
    return KhatmahPlan.fromJson(Map<String, dynamic>.from(raw));
  }

  @override
  Future<void> savePlan(KhatmahPlan plan) async {
    await _localStorage.write(AppStorageKeys.khatmahPlan, plan.toJson());
  }
}
