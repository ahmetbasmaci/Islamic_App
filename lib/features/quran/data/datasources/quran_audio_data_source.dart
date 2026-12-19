import 'dart:io';

import '../../../../core/error/exceptions/app_exceptions.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/packages/app_internet_connection/app_internet_connection.dart';
import '../../../../core/packages/audio_manager/audio_manager.dart';
import '../../../../core/services/files_service.dart';
import '../../../../core/utils/api/ayah/ayah_api.dart';
import '../../../../core/utils/api/consumer/consumer.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../quran.dart';

abstract class IQuranAudioDataSource {
  Future<bool> playPauseMultibleAudio(
    List<Ayah> ayahs,
    int startAyahIndex,
    QuranReader quranReader,
    Function(Ayah complatedAyah, bool partEnded) onComplated,
  );

  Future<bool> stopAudio();
  Future<AudioStreamModel> getAudioProgress();
  bool get isAudioPlaying;
}

class QuranAudioDataSource implements IQuranAudioDataSource {
  final IAudioPlayer _audioService;
  final IFilesService _fileService;
  final IAyahApi _ayahApi;
  final IAppInternetConnection _internetConnection;

  QuranAudioDataSource({
    required IAudioPlayer audioService,
    required ApiConsumer apiConsumer,
    required IFilesService fileService,
    required IAyahApi ayahApi,
    required IAppInternetConnection appInternetConnection,
  })  : _fileService = fileService,
        _audioService = audioService,
        _ayahApi = ayahApi,
        _internetConnection = appInternetConnection;

  @override
  Future<AudioStreamModel> getAudioProgress() {
    return _audioService.streamPosition();
  }

  @override
  Future<bool> playPauseMultibleAudio(
    List<Ayah> ayahs,
    int startAyahIndex,
    QuranReader quranReader,
    Function(Ayah complatedAyah, bool partEnded) onComplate,
  ) async {
    try {
      if (ayahs.isEmpty) {
        throw AudioException('لا توجد آيات للتشغيل');
      }

      await _fileService.ensureInitialized();
      final readerLabel = _safeReaderLabel(quranReader);

      // Surah-level streaming (e.g., official MP3Quran Shu'bah 'an 'Asim reciters)
      if (quranReader.isSurahLevelAudio) {
        final firstAyah = ayahs[startAyahIndex.clamp(0, ayahs.length - 1)];
        final localFullPath =
            _fileService.surahFullMp3Path(firstAyah.surahNumber, quranReader);
        final String resolvedSource;
        if (_isValidFile(localFullPath)) {
          resolvedSource = localFullPath;
        } else {
          final conn = await _internetConnection.checkAppConnectivity();
          if (conn == AppConnectivityResult.none) {
            throw AudioException('لا يوجد اتصال بالإنترنت لتشغيل تلاوة شعبة');
          }
          resolvedSource = _ayahApi.getSurahStreamUrl(firstAyah.surahNumber, quranReader);
        }

        // Estimate seek ratio when starting mid-surah so Shu'bah starts near the chosen ayah
        double? seekRatio;
        if (firstAyah.number > 1 && ayahs.length > 1) {
          final totalAyahsInList = ayahs.last.number;
          if (totalAyahsInList > 1) {
            seekRatio = ((firstAyah.number - 1) / totalAyahsInList).clamp(0.02, 0.96);
          }
        }

        final surahFile = AudioFile(
          path: resolvedSource,
          metasTitle: firstAyah.surahName.isNotEmpty
              ? firstAyah.surahName.removeTashkil
              : 'سورة ${firstAyah.surahNumber}',
          metasArtist: readerLabel,
          metasAlbum: 'رواية شعبة عن عاصم',
          extra: firstAyah.toJson(),
        );
        return await _audioService.playPauseMultibleAudio(
          [surahFile],
          0,
          onComplate,
          initialSeekRatio: seekRatio,
        );
      }

      // Ayah-by-ayah playback (prefers local cached MP3s, streams via HTTPS otherwise)
      final List<AudioFile> audioFiles = [];
      bool needsNetwork = false;

      for (final Ayah ayah in ayahs) {
        final surahLocalPath =
            _fileService.ayahFromSurahPath(ayah.surahNumber, ayah.number, quranReader);
        final singleLocalPath =
            _fileService.ayahPath(ayah.surahNumber, ayah.number, quranReader);

        String resolvedSource;
        if (_isValidFile(surahLocalPath)) {
          resolvedSource = surahLocalPath;
        } else if (_isValidFile(singleLocalPath)) {
          resolvedSource = singleLocalPath;
        } else {
          needsNetwork = true;
          resolvedSource = _ayahApi.getAyahDownloadUrl(
            ayah.surahNumber,
            ayah.number,
            quranReader,
          );
        }

        audioFiles.add(
          AudioFile(
            path: resolvedSource,
            metasTitle: ayah.surahName.isNotEmpty ? ayah.surahName.removeTashkil : 'القرآن الكريم',
            metasArtist: readerLabel,
            metasAlbum: ayah.number.toString(),
            extra: ayah.toJson(),
          ),
        );
      }

      if (needsNetwork) {
        final conn = await _internetConnection.checkAppConnectivity();
        if (conn == AppConnectivityResult.none) {
          throw AudioException('لا يوجد اتصال بالإنترنت والسورة غير محمّلة محلياً');
        }
      }

      return await _audioService.playPauseMultibleAudio(
        audioFiles,
        startAyahIndex,
        onComplate,
      );
    } catch (e) {
      if (e is AudioException) rethrow;
      throw AudioException(e.toString());
    }
  }

  bool _isValidFile(String path) {
    final file = File(path);
    return file.existsSync() && file.lengthSync() > 1024;
  }

  String _safeReaderLabel(QuranReader reader) {
    try {
      return reader.translatedName;
    } catch (_) {
      return reader.name;
    }
  }

  @override
  Future<bool> stopAudio() async {
    await _audioService.stopAudio();
    return true;
  }

  @override
  bool get isAudioPlaying => _audioService.isPlaying;
}
