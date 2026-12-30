import 'dart:convert';

import '../../../../core/utils/enums/enums.dart';
import '../../../quran/data/datasources/mushaf_qiraat_data_source.dart';
import '../../azkar.dart';

abstract class IZikrCardGetZikrDataSource {
  Future<List<ZikrCardModel>> getAllZikrModels(ZikrCategories zikrCategory);
}

class ZikrCardGetZikrDataSource implements IZikrCardGetZikrDataSource {
  final IMushafQiraatDataSource mushafQiraatDataSource;

  ZikrCardGetZikrDataSource({required this.mushafQiraatDataSource});

  final Map<String, List<ZikrCardModel>> _cache = {};

  @override
  Future<List<ZikrCardModel>> getAllZikrModels(ZikrCategories zikrCategory) async {
    final key = zikrCategory.name;
    final cached = _cache[key];
    if (cached != null) return cached;

    final rows = await mushafQiraatDataSource.getAzkarRowsByCategory(key);
    final result = rows.map((row) {
      final listRaw = (row['list_json'] as String?) ?? '[]';
      List<dynamic> decodedList = const [];
      if (listRaw.isNotEmpty && listRaw != '[]') {
        try {
          final parsed = jsonDecode(listRaw);
          if (parsed is List) decodedList = parsed;
        } catch (_) {}
      }
      return ZikrCardModel(
        id: (row['id'] as num?)?.toInt() ?? 0,
        title: (row['title'] as String?) ?? '',
        content: (row['content'] as String?) ?? '',
        description: (row['description'] as String?) ?? '',
        count: (row['count'] as num?)?.toInt() ?? 1,
        haveList: (row['have_list'] as num?)?.toInt() == 1,
        list: decodedList,
      );
    }).toList(growable: false);

    _cache[key] = result;
    return result;
  }
}
