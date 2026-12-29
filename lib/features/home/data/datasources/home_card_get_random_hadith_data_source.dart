import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../../config/local/l10n.dart';
import '../../../../core/services/json_service.dart';
import '../../../../core/utils/resources/app_json_paths.dart';
import '../../../quran/data/datasources/mushaf_qiraat_data_source.dart';
import '../../home.dart';

abstract class IHomeCardGetRandomHadithDataSource {
  Future<HadithCardModel> getRandomHadith();
}

class HomeCardGetRandomHadithDataSource
    implements IHomeCardGetRandomHadithDataSource {
  final IJsonService jsonService;
  final IMushafQiraatDataSource? mushafQiraatDataSource;

  HomeCardGetRandomHadithDataSource({
    required this.jsonService,
    this.mushafQiraatDataSource,
  });

  List<HadithData> allHadithData = [];
  Future<void>? _loadFuture;

  @override
  Future<HadithCardModel> getRandomHadith() async {
    // Fast O(1) SQLite path — zero full-file JSON parsing or RAM retention.
    final dbRow = await mushafQiraatDataSource?.getRandomHadithRow();
    if (dbRow != null) {
      return HadithCardModel(
        hadithBookName: AppStrings.current.appSahihBukhari,
        chapterBookname: (dbRow['book_name'] as String?) ?? '',
        chapterName: (dbRow['chapter_name'] as String?) ?? '',
        hadithId: int.tryParse((dbRow['hadith_number'] as String?) ?? '') ?? 0,
        hadithSanad: (dbRow['sanad'] as String?) ?? '',
        hadithText: (dbRow['text'] as String?) ?? '',
      );
    }

    if (allHadithData.isEmpty) {
      _loadFuture ??= _loadHadithData();
      await _loadFuture;
    }

    if (allHadithData.isEmpty) {
      throw Exception(AppStrings.current.appHomeHadithLoadError);
    }

    final rng = Random();
    for (int attempt = 0; attempt < 10; attempt++) {
      final hadithData = allHadithData[rng.nextInt(allHadithData.length)];
      if (hadithData.chapeters.isEmpty) continue;

      final chapter =
          hadithData.chapeters[rng.nextInt(hadithData.chapeters.length)];
      if (chapter.hadiths.isEmpty) continue;

      final hadith = chapter.hadiths[rng.nextInt(chapter.hadiths.length)];
      return HadithCardModel(
        hadithBookName: AppStrings.current.appSahihBukhari,
        chapterBookname: hadithData.bookName,
        chapterName: chapter.chapterName,
        hadithId: hadith.hadithId,
        hadithSanad: hadith.sanad,
        hadithText: hadith.text,
      );
    }

    throw Exception(AppStrings.current.appHomeHadithPickError);
  }

  Future<void> _loadHadithData() async {
    try {
      final rawJson = await rootBundle.loadString(AppJsonPaths.hadithBookPath);
      allHadithData = await compute(_parseHadithInIsolate, rawJson);
    } catch (_) {
      final List<dynamic> data =
          await jsonService.readJson(AppJsonPaths.hadithBookPath);
      if (data.isEmpty) return;
      allHadithData = data.map((e) => HadithData.fromJson(e)).toList();
    }
  }
}

List<HadithData> _parseHadithInIsolate(String rawJson) {
  final List<dynamic> data = json.decode(rawJson) as List<dynamic>;
  return data.map((e) => HadithData.fromJson(e)).toList();
}
