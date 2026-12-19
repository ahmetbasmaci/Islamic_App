import 'dart:io';

import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/error/exceptions/app_exceptions.dart';
import 'package:zad_almumin/core/packages/app_internet_connection/app_internet_connection.dart';
import 'package:zad_almumin/core/services/files_service.dart';
import 'package:zad_almumin/core/services/mp3quran_timing_service.dart';
import 'package:zad_almumin/core/utils/api/ayah/ayah_api.dart';
import 'package:zad_almumin/core/utils/api/consumer/consumer.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';

abstract class IQuranDownloadDataSource {
  Stream<double> downloadSurahStraem(int surahNumber, QuranReader quranReader);
  Stream<double> downloadAyahStraem(int surahNumber, int ayahNumber, QuranReader quranReader);
}

class QuranDownloadDataSource implements IQuranDownloadDataSource {
  QuranDownloadDataSource({
    required this.apiConsumer,
    required this.filesService,
    required this.ayahApi,
    required this.appInternetConnection,
  });
  final ApiConsumer apiConsumer;
  final IFilesService filesService;
  final IAyahApi ayahApi;
  final IAppInternetConnection appInternetConnection;

  @override
  Stream<double> downloadSurahStraem(int surahNumber, QuranReader quranReader) async* {
    AppConnectivityResult connectivityResult = await appInternetConnection.checkAppConnectivity();
    if (connectivityResult == AppConnectivityResult.none) {
      throw ServerException(AppStrings.current.quranNoInternetConnection);
    }

    await filesService.ensureInitialized();

    // Unified full-surah MP3 download + offline millisecond timing cache for ALL supported reciters (Hafs & Shu'bah).
    if (Mp3QuranTimingService.supportsFullSurahStream(quranReader)) {
      final url = ayahApi.getSurahStreamUrl(surahNumber, quranReader);
      final response = await apiConsumer.getStream(url);
      if (response.statusCode != 200) {
        throw ServerException(
          AppStrings.current.quranDownloadServerError(response.statusCode),
        );
      }
      final targetPath = filesService.surahFullMp3Path(surahNumber, quranReader);
      final targetFile = File(targetPath);
      await targetFile.parent.create(recursive: true);
      final partFile = File('$targetPath.part');
      if (await partFile.exists()) await partFile.delete();

      final sink = partFile.openWrite();
      final totalDataLength = response.contentLength ?? 0;
      int downloadedDataLength = 0;
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          downloadedDataLength += chunk.length;
          if (totalDataLength > 0) {
            final rawProgress = (downloadedDataLength / totalDataLength).clamp(0.0, 0.96);
            yield double.parse(rawProgress.toStringAsFixed(2));
          }
        }
        await sink.flush();
        await sink.close();
        if (await targetFile.exists()) await targetFile.delete();
        await partFile.rename(targetPath);
        // Pre-cache exact millisecond ayah timings alongside the MP3 for offline exact seeking!
        await Mp3QuranTimingService.getSurahTimings(quranReader, surahNumber);
        yield 1.0;
      } catch (_) {
        await sink.close();
        if (await partFile.exists()) await partFile.delete();
        rethrow;
      }
      return;
    }

    String url = ayahApi.getSurahZipDownloadUrl(surahNumber, quranReader);
    var response = await apiConsumer.getStream(url);
    if (response.statusCode != 200) {
      throw ServerException(
        AppStrings.current.quranDownloadServerError(response.statusCode),
      );
    }

    await filesService.deleteSurahFileIfExists(surahNumber, quranReader);

    final int totalDataLength = response.contentLength ?? 0;
    int downloadedDataLength = 0;

    await for (final element in response.stream) {
      await filesService.writeDataIntoSurahFileAsBytes(surahNumber, quranReader, element);
      downloadedDataLength += element.length;
      if (totalDataLength > 0) {
        final rawProgress = (downloadedDataLength / totalDataLength).clamp(0.0, 0.99);
        yield double.parse(rawProgress.toStringAsFixed(2));
      }
    }
    await filesService.unArchiveAndSaveSurah(surahNumber, quranReader);
    yield 1.0;
  }

  @override
  Stream<double> downloadAyahStraem(int surahNumber, int ayahNumber, QuranReader quranReader) async* {
    AppConnectivityResult connectivityResult = await appInternetConnection.checkAppConnectivity();
    if (connectivityResult == AppConnectivityResult.none) {
      throw ServerException(AppStrings.current.quranNoInternetConnection);
    }

    String url = ayahApi.getAyahDownloadUrl(surahNumber, ayahNumber, quranReader);
    var response = await apiConsumer.getStream(url);
    if (response.statusCode != 200) {
      throw ServerException(
        AppStrings.current.quranDownloadServerError(response.statusCode),
      );
    }

    await filesService.deleteAyahFileIfExists(surahNumber, ayahNumber, quranReader);

    final int totalDataLength = response.contentLength ?? 0;
    int downloadedDataLength = 0;

    await for (final element in response.stream) {
      await filesService.writeDataIntoAyahFileAsBytes(surahNumber, ayahNumber, quranReader, element);
      downloadedDataLength += element.length;
      if (totalDataLength > 0) {
        final rawProgress = (downloadedDataLength / totalDataLength).clamp(0.0, 0.99);
        yield double.parse(rawProgress.toStringAsFixed(2));
      }
    }
    yield 1.0;
  }
}
