import '../../../quran/data/datasources/mushaf_qiraat_data_source.dart';
import '../../azkar.dart';

abstract class IZikrCardGetAllahNamesDataSource {
  Future<List<AllahNamesCardModel>> getAllahNamesModels();
}

class ZikrCardGetAllahNamesDataSource implements IZikrCardGetAllahNamesDataSource {
  final IMushafQiraatDataSource mushafQiraatDataSource;

  ZikrCardGetAllahNamesDataSource({required this.mushafQiraatDataSource});

  List<AllahNamesCardModel> _result = [];

  @override
  Future<List<AllahNamesCardModel>> getAllahNamesModels() async {
    if (_result.isNotEmpty) return _result;
    final rows = await mushafQiraatDataSource.getAllahNamesRows();
    _result = rows
        .map(
          (row) => AllahNamesCardModel(
            id: (row['id'] as num?)?.toInt() ?? 0,
            name: (row['name'] as String?) ?? '',
            content: (row['content'] as String?) ?? '',
          ),
        )
        .toList(growable: false);
    return _result;
  }
}
