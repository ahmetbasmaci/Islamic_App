import 'dart:io';

import 'package:zad_almumin/core/packages/app_internet_connection/app_internet_connection.dart';
import 'package:zad_almumin/core/services/files_service.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';

import '../../../../core/error/exceptions/app_exceptions.dart';
import '../../../../core/packages/audio_manager/audio_manager.dart';
import '../../../../core/utils/api/ayah/ayah_api.dart';
import '../../../../core/utils/api/consumer/consumer.dart';
import '../../home.dart';

abstract class IHomeCardPlayPauseSingleAudioDataSource {
  Future<bool> playPauseSingleAudio(
    QuranCardModel quranCardModel,
    QuranReader quranReader,
    Function onComplated,
  );
}

class HomeCardPlayPauseSingleAudioDataSource
    implements IHomeCardPlayPauseSingleAudioDataSource {
  final IAudioPlayer audioService;
  final ApiConsumer apiConsumer;
  final IFilesService fileService;
  final IAyahApi ayahApi;
  final IAppInternetConnection appInternetConnection;

  HomeCardPlayPauseSingleAudioDataSource({
    required this.audioService,
    required this.apiConsumer,
    required this.fileService,
    required this.ayahApi,
    required this.appInternetConnection,
  });

  @override
  Future<bool> playPauseSingleAudio(
    QuranCardModel quranCardModel,
    QuranReader quranReader,
    Function onComplate,
  ) async {
    try {
      final localPath = fileService.ayahPath(
        quranCardModel.surahNumber,
        quranCardModel.ayahNumber,
        quranReader,
      );
      String sourcePath;
      if (File(localPath).existsSync()) {
        sourcePath = localPath;
      } else {
        final conn = await appInternetConnection.checkAppConnectivity();
        if (conn == AppConnectivityResult.none) {
          throw AudioException('لا يوجد اتصال بالإنترنت');
        }
        sourcePath = ayahApi.getAyahDownloadUrl(
          quranCardModel.surahNumber,
          quranCardModel.ayahNumber,
          quranReader,
        );
      }

      final audioFile = AudioFile(
        path: sourcePath,
        metasTitle: quranCardModel.surahName,
        metasArtist: '${quranCardModel.surahNumber}:${quranCardModel.ayahNumber}',
        metasAlbum: quranCardModel.ayahNumber.toString(),
      );
      return await audioService.playPauseSingleAudio(audioFile, onComplate);
    } catch (e) {
      if (e is AudioException) rethrow;
      throw AudioException(e.toString());
    }
  }
}
