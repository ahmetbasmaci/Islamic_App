import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/packages/local_storage/local_storage.dart';
import 'package:zad_almumin/core/services/files_service.dart';
import '../../../../core/services/json_service.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../../core/utils/resources/resources.dart';
import '../../quran.dart';

abstract class IQuranDataDataSource {
  Future<void> ensureLoaded();
  List<Surah> get alSurahs;
  bool get isEmpty;
  bool get isNotEmpty;
  int get surahsCount;
  Surah getSurahByPage(int page);
  Surah getSurahByName(String surahName);
  Surah getSurahByNumber(int surahNumber);
  List<Ayah> getAyahsInPage(int page);
  List<Surah> getMatchedSurah(String surahName);
  Ayah getAyah(int surahNumber, int ayahNumber);
  Ayah getRandomAyah();
  Ayah getRandomAyahBySureNumber(int sureNumber);
  int getJuzNumberByPage(int page);
  int getPageInJuz(int page);
  Future<void> saveCurrentPageIndex(int page);
  int get getSavedCurrentPageIndex;
  List<dynamic> get getSavedSearchFilterList;
  Future<void> savedSearchFilterList(List<FilterChipModel> listMap);
  List<int> searchPages(int num);
  List<Surah> searchSurahs(String query);
  List<Ayah> searchAyahs(String query);
  double get getSavedQuranFontSize;
  Future<void> saveQuranFontSize(double fontSize);
  bool get getSavedQuranTafsserMode;
  Future<void> saveQuranTafsserMode(bool quranTafsserMode);
  QuranReader get getSavedSelectedReader;
  Future<void> savedSelectedReader(QuranReader quranReader);
  List<MarkedPage> get getSavedMarkedPages;
  Future<void> savedMarkedPages(List<MarkedPage> markedPages);
  List<Ayah> get getSavedMarkedAyahs;
  Future<void> savedMarkedAyahs(List<Ayah> markedAyahs);
  Future<bool> checkIfSurahDownloadedBefore(int surahNumber, QuranReader reader);
  Future<bool> checkIfAyahDownloadedBefore(int surahNumber, int ayahNumber, QuranReader reader);
}

class QuranDataDataSource implements IQuranDataDataSource {
  final ILocalStorage _localStorage;
  final IJsonService _jsonService;
  final IFilesService _fileService;
  QuranDataDataSource({
    required ILocalStorage localStorage,
    required IJsonService jsonService,
    required IFilesService fileService,
  })  : _jsonService = jsonService,
        _localStorage = localStorage,
        _fileService = fileService {
    // _loadSurahs();
  }
  List<Surah> _surahs = [];
  Future<void>? _loadFuture;

  @override
  Future<void> ensureLoaded() {
    if (_surahs.isNotEmpty) return Future.value();
    return _loadFuture ??= loadSurahs();
  }
  @override
  bool get isEmpty => _surahs.isEmpty;
  @override
  bool get isNotEmpty => _surahs.isNotEmpty;
  @override
  int get surahsCount => _surahs.length;

  @override
  List<Surah> get alSurahs => _surahs;

  @override
  Surah getSurahByPage(int page) {
    Surah surah = _surahs.firstWhere(
      (element) => element.ayahs.first.page <= page && element.ayahs.last.page >= page,
      orElse: () => Surah.empty(),
    );

    return surah;
  }

  @override
  Surah getSurahByName(String surahName) {
    Surah surah = _surahs.firstWhere(
      (element) => element.name.removeTashkil == surahName.removeTashkil,
      orElse: () => Surah.empty(),
    );
    return surah;
  }

  @override
  Surah getSurahByNumber(int surahNumber) {
    // while (_surahs.isEmpty) {

    // }
    Surah surah = _surahs.firstWhere(
      (element) => element.number == surahNumber,
      orElse: () => Surah.empty(),
    );
    return surah;
  }

  @override
  List<Ayah> getAyahsInPage(int page) {
    // while (_surahs.isEmpty) {
    // await Future.delayed(const Duration(seconds: 1));
    // }

    List<Ayah> allAyahsInPage = [];
    for (var surah in _surahs) {
      // List<Ayah> ayahs = [];
      if (surah.ayahs.first.page <= page && surah.ayahs.last.page >= page) {
        for (var ayah in surah.ayahs) {
          // if (ayah.page == page) ayahs.add(ayah);
          if (ayah.page == page) allAyahsInPage.add(ayah);
        }
        // allAyahsInPage.add(ayahs);
      }
    }
    return allAyahsInPage;
  }

  @override
  List<Surah> getMatchedSurah(String surahName) {
    List<Surah> matchedSurah = _surahs
        .where(
          (element) => element.name.removeTashkilAndSpace.contains(surahName.removeTashkilAndSpace),
        )
        .toList();
    return matchedSurah;
  }

  @override
  Ayah getAyah(int surahNumber, int ayahNumber) {
    final List<Ayah> ayahs = getSurahByNumber(surahNumber).ayahs;
    if (ayahs.isEmpty) return Ayah.empty();
    if (ayahs.last.number >= ayahNumber) {
      return ayahs.firstWhere(
        (element) => element.number == ayahNumber,
        orElse: () => Ayah.empty(),
      );
    }
    return getRandomAyah();
  }

  @override
  Ayah getRandomAyah() {
    if (_surahs.isEmpty) return Ayah.empty();
    final int randomSureNumber = Random().nextInt(_surahs.length) + 1;
    return getRandomAyahBySureNumber(randomSureNumber);
  }

  @override
  Ayah getRandomAyahBySureNumber(int sureNumber) {
    final List<Ayah> ayahs = getSurahByNumber(sureNumber).ayahs;
    if (ayahs.isEmpty) return Ayah.empty();
    final int randomAyah = Random().nextInt(ayahs.length);
    return ayahs.elementAt(randomAyah);
  }

  @override
  int getJuzNumberByPage(int page) {
    final ayahs = getAyahsInPage(page);
    if (ayahs.isNotEmpty) {
      return ayahs.first.juz;
    }
    final juz = (page / 20).ceil();
    return min(max(juz, 1), 30);
  }

  @override
  int getPageInJuz(int page) {
    final juz = getJuzNumberByPage(page);
    int firstPageOfJuz = page;
    for (int p = page; p >= 1; p--) {
      if (getJuzNumberByPage(p) != juz) {
        firstPageOfJuz = p + 1;
        break;
      }
      if (p == 1) firstPageOfJuz = 1;
    }
    return page - firstPageOfJuz + 1;
  }

  Future<void> loadSurahs() async {
    if (_surahs.isNotEmpty) return;
    try {
      final rawJson = await rootBundle.loadString(AppJsonPaths.allQuranPath);
      _surahs = await compute(_parseSurahsInIsolate, rawJson);
    } catch (_) {
      final List<dynamic> data = await _jsonService.readJson(AppJsonPaths.allQuranPath);
      if (data.isEmpty) return;
      _surahs = data.map((e) => Surah.fromJson(e)).toList();
    }
  }

  @override
  int get getSavedCurrentPageIndex => _localStorage.read<int>(AppStorageKeys.pageIndex) ?? 0;

  @override
  Future<void> saveCurrentPageIndex(int page) async {
    await _localStorage.write(AppStorageKeys.pageIndex, page);
  }

  @override
  List<dynamic> get getSavedSearchFilterList => _localStorage.read(AppStorageKeys.searchFilterList) ?? [];

  @override
  Future<void> savedSearchFilterList(List<FilterChipModel> filterChipModels) async {
    List<Map> listMap = filterChipModels.map((e) => e.toJson()).toList();
    await _localStorage.write(AppStorageKeys.searchFilterList, listMap);
  }

  @override
  List<int> searchPages(int num) {
    List<int> pages = [];
    for (var i = 1; i <= 604; i++) {
      if (i.toString().contains(num.toString())) pages.add(i);
    }
    return pages;
  }

  @override
  List<Surah> searchSurahs(String query) {
    List<Surah> matchedSurahs = [];
    for (var i = 0; i < alSurahs.length; i++) {
      if (_surahs[i].name.removeTashkilAndSpace.contains(query.removeTashkilAndSpace)) matchedSurahs.add(_surahs[i]);
    }
    return matchedSurahs;
  }

  @override
  List<Ayah> searchAyahs(String query) {
    List<Ayah> matchedAyahs = [];
    for (var i = 0; i < alSurahs.length; i++) {
      for (var j = 0; j < alSurahs[i].ayahs.length; j++) {
        if (alSurahs[i].ayahs[j].text.removeTashkilAndSpace.contains(query.removeTashkilAndSpace))
          matchedAyahs.add(_surahs[i].ayahs[j]);
      }
    }
    return matchedAyahs;
  }

  @override
  double get getSavedQuranFontSize =>
      _localStorage.read<double>(AppStorageKeys.quranFontSize) ?? AppSizes.minQuranFontSize;

  @override
  bool get getSavedQuranTafsserMode => _localStorage.read<bool>(AppStorageKeys.quranTafsserMode) ?? false;

  @override
  Future<void> saveQuranFontSize(double fontSize) async {
    await _localStorage.write(AppStorageKeys.quranFontSize, fontSize);
  }

  @override
  Future<void> saveQuranTafsserMode(bool quranTafsserMode) async {
    await _localStorage.write(AppStorageKeys.quranTafsserMode, quranTafsserMode);
  }

  @override
  QuranReader get getSavedSelectedReader {
    final idx = _localStorage.read<int>(AppStorageKeys.selectedReader) ?? 0;
    if (idx < 0 || idx >= QuranReader.values.length) {
      return QuranReader.values.first;
    }
    return QuranReader.values[idx];
  }

  @override
  Future<void> savedSelectedReader(QuranReader quranReader) async {
    await _localStorage.write(AppStorageKeys.selectedReader, quranReader.index);
  }

  @override
  List<MarkedPage> get getSavedMarkedPages {
    var listMap = _localStorage.read<List<dynamic>>(AppStorageKeys.markedPages) ?? [];
    return listMap.map((e) => MarkedPage.fromJson(e)).toList();
  }

  @override
  Future<void> savedMarkedPages(List<MarkedPage> markedPages) async {
    var listMap = markedPages.map((e) => e.toJson()).toList();
    await _localStorage.write(AppStorageKeys.markedPages, listMap);
  }

  @override
  List<Ayah> get getSavedMarkedAyahs {
    var listMap = _localStorage.read<List<dynamic>>(AppStorageKeys.markedAyahs) ?? [];
    return listMap.map((e) => Ayah.fromJson(e)).toList();
  }

  @override
  Future<void> savedMarkedAyahs(List<Ayah> markedAyahs) async {
    var listMap = markedAyahs.map((e) => e.toJson()).toList();
    await _localStorage.write(AppStorageKeys.markedAyahs, listMap);
  }

  @override
  Future<bool> checkIfSurahDownloadedBefore(int surahNumber, QuranReader reader) async {
    bool fileExist = await _fileService.checkIfSurahFileDownloaded(surahNumber, reader);
    return fileExist;
  }

  @override
  Future<bool> checkIfAyahDownloadedBefore(int surahNumber, int ayahNumber, QuranReader reader) async {
    bool fileExist = await _fileService.checkIfAyahFileDownloaded(surahNumber, ayahNumber, reader);
    return fileExist;
  }
}

List<Surah> _parseSurahsInIsolate(String rawJson) {
  final List<dynamic> data = json.decode(rawJson) as List<dynamic>;
  return data.map((e) => Surah.fromJson(e)).toList();
}
