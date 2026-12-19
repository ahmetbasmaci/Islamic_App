import 'dart:io';

import '../../../../config/local/l10n.dart';
import '../../../../core/error/exceptions/app_exceptions.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/packages/app_internet_connection/app_internet_connection.dart';
import '../../../../core/packages/audio_manager/audio_manager.dart';
import '../../../../core/services/files_service.dart';
import '../../../../core/services/mp3quran_timing_service.dart';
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
      final s = AppStrings.current;
      if (ayahs.isEmpty) {
        throw AudioException(s.quranNoAyahsToPlay);
      }

      await _fileService.ensureInitialized();
      final readerLabel = _safeReaderLabel(quranReader);
      final firstAyah = ayahs[startAyahIndex.clamp(0, ayahs.length - 1)];

      // Detect if the user requested custom per-ayah repeat (e.g., ayahRepeat > 1)
      final hasAyahRepetition = ayahs.length >= 2 && ayahs[0].number == ayahs[1].number;

      // Unified Full-Surah MP3 + Exact Millisecond Ayah Timing Engine
      // Works identically across BOTH Hafs and Shu'bah so the system media widget &
      // floating mini player ALWAYS show the full surah duration while starting at the exact ayah!
      if (!hasAyahRepetition && Mp3QuranTimingService.supportsFullSurahStream(quranReader)) {
        final localFullPath =
            _fileService.surahFullMp3Path(firstAyah.surahNumber, quranReader);
        final String resolvedSource;
        if (_isValidFile(localFullPath)) {
          resolvedSource = localFullPath;
        } else {
          final conn = await _internetConnection.checkAppConnectivity();
          if (conn == AppConnectivityResult.none) {
            throw AudioException(s.quranNoInternetSurahNotDownloaded);
          }
          resolvedSource = _ayahApi.getSurahStreamUrl(firstAyah.surahNumber, quranReader);
        }

        // Load exact millisecond ayah timings (cached locally for offline & instant reuse)
        final timings = await Mp3QuranTimingService.getSurahTimings(
          quranReader,
          firstAyah.surahNumber,
        );

        Duration? initialPosition;
        double? fallbackSeekRatio;

        final exactStartMs = Mp3QuranTimingService.findStartMsForAyah(timings, firstAyah.number);
        if (exactStartMs != null) {
          initialPosition = Duration(milliseconds: exactStartMs);
        } else if (firstAyah.number > 1) {
          fallbackSeekRatio = Mp3QuranTimingService.estimateCharWeightedRatio(
            ayahs,
            firstAyah.number,
          );
          if (fallbackSeekRatio <= 0.01 && ayahs.last.number > 1) {
            fallbackSeekRatio = ((firstAyah.number - 1) / ayahs.last.number).clamp(0.02, 0.96);
          }
        }

        final riwayahName = quranReader.isSurahLevelAudio
            ? RiwayahCatalog.shubah.localizedName(s)
            : RiwayahCatalog.hafs.localizedName(s);
        final riwayahAlbum = s.quranRiwayahAlbumLabel(riwayahName);
        final surahFile = AudioFile(
          path: resolvedSource,
          metasTitle: firstAyah.surahName.isNotEmpty
              ? firstAyah.surahName.removeTashkil
              : s.quranSurahNumberLabel(firstAyah.surahNumber),
          metasArtist: readerLabel,
          metasAlbum: riwayahAlbum,
          extra: firstAyah.toJson(),
        );
        return await _audioService.playPauseMultibleAudio(
          [surahFile],
          0,
          onComplate,
          initialPosition: initialPosition,
          initialSeekRatio: fallbackSeekRatio,
          ayahTimings: timings,
          timingAyahs: ayahs,
        );
      }

      // Ayah-by-ayah fallback (for per-ayah memorization repetition or EveryAyah-only reciters)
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
            metasTitle: ayah.surahName.isNotEmpty ? ayah.surahName.removeTashkil : s.quran,
            metasArtist: readerLabel,
            metasAlbum: s.quranAyahNumberShort(ayah.number),
            extra: ayah.toJson(),
          ),
        );
      }

      if (needsNetwork) {
        final conn = await _internetConnection.checkAppConnectivity();
        if (conn == AppConnectivityResult.none) {
          throw AudioException(s.quranNoInternetSurahNotDownloaded);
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
