import '../../../../config/local/l10n.dart';
import '../../../quran/data/datasources/mushaf_qiraat_data_source.dart';
import '../../home.dart';

abstract class IHomeCardGetRandomHadithDataSource {
  Future<HadithCardModel> getRandomHadith();
}

class HomeCardGetRandomHadithDataSource
    implements IHomeCardGetRandomHadithDataSource {
  final IMushafQiraatDataSource mushafQiraatDataSource;

  HomeCardGetRandomHadithDataSource({
    required this.mushafQiraatDataSource,
  });

  @override
  Future<HadithCardModel> getRandomHadith() async {
    // Pure O(1) SQLite random query — zero JSON assets or RAM retention.
    final dbRow = await mushafQiraatDataSource.getRandomHadithRow();
    if (dbRow == null) {
      throw Exception(AppStrings.current.appHomeHadithLoadError);
    }
    return HadithCardModel(
      hadithBookName: AppStrings.current.appSahihBukhari,
      chapterBookname: (dbRow['book_name'] as String?) ?? '',
      chapterName: (dbRow['chapter_name'] as String?) ?? '',
      hadithId: int.tryParse((dbRow['hadith_number'] as String?) ?? '') ?? 0,
      hadithSanad: (dbRow['sanad'] as String?) ?? '',
      hadithText: (dbRow['text'] as String?) ?? '',
    );
  }
}
