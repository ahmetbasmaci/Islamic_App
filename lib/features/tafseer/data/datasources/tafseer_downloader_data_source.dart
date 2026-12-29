import 'dart:io';

import 'package:http/http.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/services/files_service.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import '../../../../core/utils/api/consumer/api_consumer.dart';
import '../../../../core/utils/firebase/firebase.dart';
import '../../tafseer.dart';

abstract class ITafseerDownloaderDataSource {
  Stream<double> downloadTafseerStream(int tafseerId);
  Future<bool> downloadTafseer(int tafseerId);
}

class TafseerDownloaderDataSource implements ITafseerDownloaderDataSource {
  final IFirebaseStorageConsumer firebaseStorageConsumer;
  final ApiConsumer apiConsumer;
  final IFilesService filesService;

  TafseerDownloaderDataSource({
    required this.firebaseStorageConsumer,
    required this.apiConsumer,
    required this.filesService,
  });

  List<TafseerManagerModel> allTafseerData = [];

  @override
  Stream<double> downloadTafseerStream(int tafseerId) async* {
    await filesService.ensureInitialized();
    final String downloadUrl = await firebaseStorageConsumer.getUrl(
        FireBaseStorageFileName.tafseers, tafseerId);

    final StreamedResponse response = await apiConsumer.getStream(downloadUrl);
    if (response.statusCode != 200) {
      throw Exception(
          AppStrings.current.quranTafseerDownloadFailed(response.statusCode));
    }

    final targetPath = filesService.tafseerFilePath(tafseerId);
    final targetFile = File(targetPath);
    await targetFile.parent.create(recursive: true);
    final partFile = File('$targetPath.part');
    if (await partFile.exists()) await partFile.delete();

    final sink = partFile.openWrite();
    final int totalDataLength = response.contentLength ?? 0;
    int downloadedDataLength = 0;

    try {
      await for (final element in response.stream) {
        sink.add(element);
        downloadedDataLength += element.length;
        if (totalDataLength > 0) {
          final rawProgress =
              (downloadedDataLength / totalDataLength).clamp(0.0, 0.99);
          yield double.parse(rawProgress.toStringAsFixed(2));
        } else {
          yield 0.5;
        }
      }
      await sink.flush();
      await sink.close();

      if (downloadedDataLength < 10) {
        throw Exception(AppStrings.current.quranTafseerDownloadFailed(0));
      }

      if (await targetFile.exists()) await targetFile.delete();
      await partFile.rename(targetPath);
      yield 1.0;
    } catch (_) {
      await sink.close();
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  @override
  Future<bool> downloadTafseer(int tafseerId) async {
    await filesService.ensureInitialized();
    final String downloadUrl = await firebaseStorageConsumer.getUrl(
        FireBaseStorageFileName.tafseers, tafseerId);

    final Response response = await apiConsumer.get(downloadUrl);
    if (response.statusCode != 200 || response.bodyBytes.length < 10) {
      throw Exception(
          AppStrings.current.quranTafseerDownloadFailed(response.statusCode));
    }

    await filesService.writeDataIntoTafseerFileAsBytes(
        tafseerId, response.bodyBytes);
    return true;
  }
}
