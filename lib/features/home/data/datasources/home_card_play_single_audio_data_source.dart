import 'dart:io';

import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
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
    if (quranCardModel.surahNumber <= 0 || quranCardModel.ayahNumber <= 0) {
      throw AudioException(AppStrings.current.appHomeAudioAyahInvalid);
    }

    final effectiveReader = quranReader.isSurahLevelAudio ? QuranReader.alafasi : quranReader;

    await fileService.ensureInitialized();

    final localAyahPath = fileService.ayahPath(
      quranCardModel.surahNumber,
      quranCardModel.ayahNumber,
      effectiveReader,
    );
    final localSurahAyahPath = fileService.ayahFromSurahPath(
      quranCardModel.surahNumber,
      quranCardModel.ayahNumber,
      effectiveReader,
    );

    // 1. Prefer valid non-empty cached local MP3 if already downloaded
    final validLocalPath = _resolveValidLocalFile(localAyahPath) ??
        _resolveValidLocalFile(localSurahAyahPath);

    if (validLocalPath != null) {
      try {
        return await _playFromSource(
          sourcePath: validLocalPath,
          quranCardModel: quranCardModel,
          onComplate: onComplate,
        );
      } catch (_) {
        // Corrupt local file -> delete it and seamlessly fall back to live streaming
        try {
          await File(validLocalPath).delete();
        } catch (_) {}
      }
    }

    // 2. Stream directly over HTTPS without forcing a slow pre-download
    final conn = await appInternetConnection.checkAppConnectivity();
    if (conn == AppConnectivityResult.none) {
      throw AudioException(AppStrings.current.appHomeAudioNoInternet);
    }

    final primaryUrl = ayahApi.getAyahDownloadUrl(
      quranCardModel.surahNumber,
      quranCardModel.ayahNumber,
      effectiveReader,
    );

    try {
      return await _playFromSource(
        sourcePath: primaryUrl,
        quranCardModel: quranCardModel,
        onComplate: onComplate,
      );
    } catch (_) {
      // 3. Automatic fallback to Alafasy mirror if selected reader URL failed
      if (effectiveReader != QuranReader.alafasi) {
        try {
          final fallbackUrl = ayahApi.getAyahDownloadUrl(
            quranCardModel.surahNumber,
            quranCardModel.ayahNumber,
            QuranReader.alafasi,
          );
          return await _playFromSource(
            sourcePath: fallbackUrl,
            quranCardModel: quranCardModel,
            onComplate: onComplate,
          );
        } catch (_) {}
      }
      throw AudioException(AppStrings.current.appHomeAudioPlayError);
    }
  }

  String? _resolveValidLocalFile(String path) {
    final file = File(path);
    if (!file.existsSync()) return null;
    try {
      if (file.lengthSync() > 1024) return path;
      // Clean up empty/corrupt partial file left by older builds
      file.deleteSync();
    } catch (_) {}
    return null;
  }

  Future<bool> _playFromSource({
    required String sourcePath,
    required QuranCardModel quranCardModel,
    required Function onComplate,
  }) async {
    final audioFile = AudioFile(
      path: sourcePath,
      metasTitle: quranCardModel.surahName,
      metasArtist: '${quranCardModel.surahNumber}:${quranCardModel.ayahNumber}',
      metasAlbum: quranCardModel.ayahNumber.toString(),
    );
    return audioService.playPauseSingleAudio(audioFile, onComplate);
  }
}
