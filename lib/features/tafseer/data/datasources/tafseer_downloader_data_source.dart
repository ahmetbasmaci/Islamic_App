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
    final String downloadUrl =
        await firebaseStorageConsumer.getUrl(FireBaseStorageFileName.tafseers, tafseerId);

    final StreamedResponse response = await apiConsumer.getStream(downloadUrl);
    if (response.statusCode != 200) {
      throw Exception(AppStrings.current.quranTafseerDownloadFailed(response.statusCode));
    }

    // Clear any stale/partial file from a previous failed attempt before writing chunks
    await filesService.deleteTafseerFileIfExists(tafseerId);

    final int totalDataLength = response.contentLength ?? 0;
    int downloadedDataLength = 0;

    await for (final element in response.stream) {
      await filesService.writeDataIntoTafseerFileAsBytes(tafseerId, element);
      downloadedDataLength += element.length;
      if (totalDataLength > 0) {
        final rawProgress = (downloadedDataLength / totalDataLength).clamp(0.0, 0.99);
        yield double.parse(rawProgress.toStringAsFixed(2));
      } else {
        yield 0.5;
      }
    }
    yield 1.0;
  }

  @override
  Future<bool> downloadTafseer(int tafseerId) async {
    final String downloadUrl =
        await firebaseStorageConsumer.getUrl(FireBaseStorageFileName.tafseers, tafseerId);

    final Response response = await apiConsumer.get(downloadUrl);
    if (response.statusCode != 200) {
      throw Exception(AppStrings.current.quranTafseerDownloadFailed(response.statusCode));
    }

    await filesService.deleteTafseerFileIfExists(tafseerId);
    await filesService.writeDataIntoTafseerFileAsBytes(tafseerId, response.bodyBytes);
    return true;
  }
}
