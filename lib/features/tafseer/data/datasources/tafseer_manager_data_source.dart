import '../../../../core/services/files_service.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../quran/data/datasources/mushaf_qiraat_data_source.dart';
import '../../tafseer.dart';

abstract class ITafseerManagertaSource {
  Future<List<TafseerManagerModel>> get getAllTafsers;
}

class TafseerManagerDataSource implements ITafseerManagertaSource {
  final IMushafQiraatDataSource mushafQiraatDataSource;
  final IFilesService filesService;

  TafseerManagerDataSource({
    required this.mushafQiraatDataSource,
    required this.filesService,
  });

  List<TafseerManagerModel> allTafseerData = [];

  @override
  Future<List<TafseerManagerModel>> get getAllTafsers async {
    if (allTafseerData.isEmpty) await _loadTafseerData();
    await _updateTafseersDownloadState();
    return allTafseerData;
  }

  Future<void> _loadTafseerData() async {
    final rows = await mushafQiraatDataSource.getTafseersCatalogRows();
    if (rows.isEmpty) return;
    allTafseerData = rows
        .map(
          (r) => TafseerManagerModel.fromJson({
            'id': r['id'],
            'name': r['name'],
            'language': r['language'],
            'author': r['author'],
            'book_name': r['book_name'],
            'downloadState': 'notDownloaded',
          }),
        )
        .toList();
  }

  Future<void> _updateTafseersDownloadState() async {
    for (var element in allTafseerData) {
      if (element.id == SelectedTafseerIdModel.defaultArabicTafseerId) {
        element.downloadState = DownloadState.downloaded;
        continue;
      }
      bool downloaded = await filesService.checkIfTafseerFileDownloaded(element.id);
      if (downloaded) {
        element.downloadState = DownloadState.downloaded;
      }
    }
  }
}
