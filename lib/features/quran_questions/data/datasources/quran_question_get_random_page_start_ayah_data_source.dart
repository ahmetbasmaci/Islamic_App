import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../../core/services/json_service.dart';
import '../../../../core/utils/resources/resources.dart';
import '../../../quran/quran.dart';

abstract class IQuranQuestionGetRandomPageStartAyahDataSource {
  Future<void> ensureLoaded();
  Ayah getRandomPageStartAyah(int juzFrom, int juzTo, int pageFrom, int pageTo);
}

class QuranQuestionGetRandomPageStartAyahDataSource
    implements IQuranQuestionGetRandomPageStartAyahDataSource {
  List<List<Ayah>> _pagesFirstAyahs = [];
  Future<void>? _loadFuture;
  final IJsonService jsonService;

  QuranQuestionGetRandomPageStartAyahDataSource({required this.jsonService});

  @override
  Future<void> ensureLoaded() {
    if (_pagesFirstAyahs.isNotEmpty) return Future.value();
    return _loadFuture ??= loadPagesFirstAyahs();
  }

  Future<void> loadPagesFirstAyahs() async {
    if (_pagesFirstAyahs.isNotEmpty) return;
    try {
      final rawJson = await rootBundle.loadString(AppJsonPaths.firstAyahsFromEachPage);
      _pagesFirstAyahs = await compute(_parseFirstAyahsInIsolate, rawJson);
    } catch (_) {
      final List<dynamic> data = await jsonService.readJson(AppJsonPaths.firstAyahsFromEachPage);
      if (data.isEmpty) return;
      _pagesFirstAyahs = _parseDataList(data);
    }
  }

  @override
  Ayah getRandomPageStartAyah(int juzFrom, int juzTo, int pageFrom, int pageTo) {
    if (_pagesFirstAyahs.isEmpty) return Ayah.empty();

    int randomJuz = juzFrom - 1;
    if (juzTo != juzFrom) {
      randomJuz = (Random().nextInt(juzTo - juzFrom + 1) + juzFrom) - 1;
    }
    randomJuz = randomJuz.clamp(0, _pagesFirstAyahs.length - 1);

    int randomPage = pageFrom - 1;
    if (pageTo != pageFrom) {
      randomPage = (Random().nextInt(pageTo - pageFrom + 1) + pageFrom) - 1;
    }
    final juzPages = _pagesFirstAyahs[randomJuz];
    if (juzPages.isEmpty) return Ayah.empty();
    randomPage = randomPage.clamp(0, juzPages.length - 1);

    return juzPages[randomPage];
  }
}

List<List<Ayah>> _parseFirstAyahsInIsolate(String rawJson) {
  final List<dynamic> data = json.decode(rawJson) as List<dynamic>;
  return _parseDataList(data);
}

List<List<Ayah>> _parseDataList(List<dynamic> data) {
  final result = <List<Ayah>>[];
  for (final juz in data) {
    final pageFirstAyahs = <Ayah>[];
    for (final ayahJson in juz as List<dynamic>) {
      pageFirstAyahs.add(Ayah.fromJson(ayahJson));
    }
    result.add(pageFirstAyahs);
  }
  return result;
}
