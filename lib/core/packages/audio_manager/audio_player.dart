import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart' as just_audio;
import 'package:just_audio_background/just_audio_background.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/services/mp3quran_timing_service.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';
import 'package:zad_almumin/src/injection_container.dart';
import '../../../features/quran/quran.dart';
import 'audio_manager.dart';
import 'background_audio_bootstrap.dart';

abstract class IAudioPlayer {
  static const double minSpeed = 1.0;
  static const double maxSpeed = 1.5;
  static const List<double> speedPresets = [1.0, 1.15, 1.25, 1.35, 1.5];

  Future<bool> playPauseSingleAudio(AudioFile audioFile, Function onComplate);
  Future<bool> playPauseMultibleAudio(
    List<AudioFile> audioFiles,
    int startAyahIndex,
    Function(Ayah complatedAyah, bool partEnded) onComplate, {
    bool loopPlaylist = false,
    bool loopSingleAyah = false,
    Duration? initialPosition,
    double? initialSeekRatio,
    Duration? clipStart,
    Duration? clipEnd,
    List<AyahTimingSegment>? ayahTimings,
    List<Ayah>? timingAyahs,
  });
  Future<void> pause();
  Future<bool> togglePlayPauseCurrent();
  Future<void> seekRelative(Duration delta);
  Future<void> skipToNext();
  Future<void> skipToPrevious();
  Future<void> stopAudio();
  Future<AudioStreamModel> streamPosition();
  Stream<Duration> get livePositionStream;
  Stream<Duration?> get liveDurationStream;
  double get playbackSpeed;
  ValueListenable<double> get playbackSpeedListenable;
  Future<void> setPlaybackSpeed(double speed);
  Future<double> cyclePlaybackSpeed();
  bool get isPlaying;
}

class AudioPlayer implements IAudioPlayer {
  just_audio.AudioPlayer? _playerInstance;

  AudioPlayerType audioPlayerType = AudioPlayerType.none;
  String? _currentSinglePath;
  List<AudioFile> _currentPlaylistFiles = [];
  StreamSubscription<just_audio.PlayerState>? _playerStateSub;
  StreamSubscription<int?>? _currentIndexSub;
  StreamSubscription<Duration>? _timingPosSub;
  int? _lastTrackedIndex;
  List<AyahTimingSegment> _activeTimings = const [];
  Map<int, Ayah> _activeTimingAyahByNum = const {};
  int? _lastTimedAyahNum;
  late final ValueNotifier<double> _speedNotifier = ValueNotifier<double>(_readSavedSpeed());

  static double _readSavedSpeed() {
    try {
      final raw = GetItManager.instance.localStorage.read<num>(AppStorageKeys.quranPlaybackSpeed);
      if (raw != null) {
        return raw.toDouble().clamp(IAudioPlayer.minSpeed, IAudioPlayer.maxSpeed);
      }
    } catch (_) {}
    return IAudioPlayer.minSpeed;
  }

  @override
  double get playbackSpeed => _speedNotifier.value;

  @override
  ValueListenable<double> get playbackSpeedListenable => _speedNotifier;

  @override
  Future<void> setPlaybackSpeed(double speed) async {
    final clamped = double.parse(
      speed.clamp(IAudioPlayer.minSpeed, IAudioPlayer.maxSpeed).toStringAsFixed(2),
    );
    _speedNotifier.value = clamped;
    try {
      await GetItManager.instance.localStorage.write(AppStorageKeys.quranPlaybackSpeed, clamped);
    } catch (_) {}
    if (_playerInstance != null) {
      await _playerInstance!.setSpeed(clamped);
    }
  }

  @override
  Future<double> cyclePlaybackSpeed() async {
    const presets = IAudioPlayer.speedPresets;
    final current = _speedNotifier.value;
    double next = presets.first;
    for (final p in presets) {
      if (p > current + 0.01) {
        next = p;
        break;
      }
    }
    await setPlaybackSpeed(next);
    return next;
  }

  Future<just_audio.AudioPlayer> _ensurePlayer() async {
    if (_playerInstance != null) return _playerInstance!;
    await BackgroundAudioBootstrap.ensureInitialized();
    _playerInstance = just_audio.AudioPlayer();
    await _playerInstance!.setSpeed(_speedNotifier.value);
    return _playerInstance!;
  }

  @override
  bool get isPlaying => audioPlayerType.isPlaying || (_playerInstance?.playing ?? false);

  bool get isPaused =>
      audioPlayerType == AudioPlayerType.singlePauesed ||
      audioPlayerType == AudioPlayerType.multiblePaused;

  @override
  Future<bool> playPauseSingleAudio(
    AudioFile audioFile,
    Function onComplate,
  ) async {
    if (audioPlayerType == AudioPlayerType.playingSingle) {
      await pause();
      return false;
    }
    return _playSingle(audioFile, onComplate);
  }

  Future<bool> _playSingle(AudioFile audioFile, Function onComplate) async {
    final player = await _ensurePlayer();
    if (audioPlayerType == AudioPlayerType.singlePauesed &&
        _currentSinglePath == audioFile.path) {
      audioPlayerType = AudioPlayerType.playingSingle;
      unawaited(player.play());
      return true;
    }

    await stopAudio();
    _currentSinglePath = audioFile.path;
    audioPlayerType = AudioPlayerType.playingSingle;

    await player.setLoopMode(just_audio.LoopMode.off);
    await player.setAudioSource(_buildAudioSource(audioFile, 0));

    _playerStateSub = player.playerStateStream.listen((state) {
      if (state.processingState == just_audio.ProcessingState.completed &&
          audioPlayerType == AudioPlayerType.playingSingle) {
        audioPlayerType = AudioPlayerType.none;
        _currentSinglePath = null;
        onComplate();
      }
    });

    unawaited(player.play());
    return true;
  }

  @override
  Future<bool> playPauseMultibleAudio(
    List<AudioFile> audioFiles,
    int startAyahIndex,
    Function(Ayah complatedAyah, bool partEnded) onComplate, {
    bool loopPlaylist = false,
    bool loopSingleAyah = false,
    Duration? initialPosition,
    double? initialSeekRatio,
    Duration? clipStart,
    Duration? clipEnd,
    List<AyahTimingSegment>? ayahTimings,
    List<Ayah>? timingAyahs,
  }) async {
    final hasExplicitJump = initialPosition != null ||
        initialSeekRatio != null ||
        clipStart != null ||
        clipEnd != null;
    if (audioPlayerType == AudioPlayerType.playingMultible &&
        _isSamePlaylist(audioFiles) &&
        !hasExplicitJump) {
      await pause();
      return false;
    }
    return _playMultiple(
      audioFiles,
      startAyahIndex,
      onComplate,
      loopPlaylist: loopPlaylist,
      loopSingleAyah: loopSingleAyah,
      initialPosition: initialPosition,
      initialSeekRatio: initialSeekRatio,
      clipStart: clipStart,
      clipEnd: clipEnd,
      ayahTimings: ayahTimings,
      timingAyahs: timingAyahs,
    );
  }

  Future<bool> _playMultiple(
    List<AudioFile> audioFiles,
    int startIndex,
    Function(Ayah complatedAyah, bool partEnded) onComplate, {
    bool loopPlaylist = false,
    bool loopSingleAyah = false,
    Duration? initialPosition,
    double? initialSeekRatio,
    Duration? clipStart,
    Duration? clipEnd,
    List<AyahTimingSegment>? ayahTimings,
    List<Ayah>? timingAyahs,
  }) async {
    if (audioFiles.isEmpty) {
      throw Exception(_safeLocalized((s) => s.quranNoAyahsToPlay, 'No ayahs available to play'));
    }

    final player = await _ensurePlayer();
    final isClipped = clipStart != null && clipEnd != null && clipEnd > clipStart;
    final hasExplicitJump = initialPosition != null ||
        initialSeekRatio != null ||
        clipStart != null ||
        clipEnd != null;

    // Fast in-place seek if the exact same full-surah track is already loaded!
    if (!isClipped &&
        (audioPlayerType == AudioPlayerType.playingMultible ||
            audioPlayerType == AudioPlayerType.multiblePaused) &&
        _isSamePlaylist(audioFiles) &&
        audioFiles.length == 1 &&
        initialPosition != null) {
      _lastTimedAyahNum = Mp3QuranTimingService.findAyahAtPositionMs(
        _activeTimings,
        initialPosition.inMilliseconds,
      );
      await player.seek(initialPosition);
      audioPlayerType = AudioPlayerType.playingMultible;
      unawaited(player.play());
      return true;
    }

    if (audioPlayerType == AudioPlayerType.multiblePaused &&
        _isSamePlaylist(audioFiles) &&
        !hasExplicitJump) {
      audioPlayerType = AudioPlayerType.playingMultible;
      unawaited(player.play());
      return true;
    }

    await stopAudio();
    _currentPlaylistFiles = List<AudioFile>.from(audioFiles);
    _activeTimings = isClipped ? const [] : (ayahTimings ?? const []);
    _activeTimingAyahByNum = isClipped
        ? const {}
        : {
            if (timingAyahs != null)
              for (final a in timingAyahs) a.number: a,
          };

    final safeStartIndex = startIndex.clamp(0, _currentPlaylistFiles.length - 1);
    _lastTrackedIndex = safeStartIndex;
    audioPlayerType = AudioPlayerType.playingMultible;

    final sources = List<just_audio.AudioSource>.generate(
      _currentPlaylistFiles.length,
      (i) => _buildAudioSource(
        _currentPlaylistFiles[i],
        i,
        clipStart: isClipped ? clipStart : null,
        clipEnd: isClipped ? clipEnd : null,
      ),
    );

    final loopMode = loopSingleAyah
        ? just_audio.LoopMode.one
        : (loopPlaylist ? just_audio.LoopMode.all : just_audio.LoopMode.off);
    await player.setLoopMode(loopMode);
    await player.setSpeed(_speedNotifier.value);
    await player.setAudioSources(
      sources,
      initialIndex: safeStartIndex,
      initialPosition: isClipped ? Duration.zero : (initialPosition ?? Duration.zero),
    );

    if (!isClipped && initialPosition != null && initialPosition > Duration.zero) {
      _lastTimedAyahNum = Mp3QuranTimingService.findAyahAtPositionMs(
        _activeTimings,
        initialPosition.inMilliseconds,
      );
    } else if (!isClipped &&
        initialSeekRatio != null &&
        initialSeekRatio > 0.01 &&
        initialSeekRatio < 0.98) {
      final duration = player.duration ??
          await player.durationStream
              .firstWhere((d) => d != null && d > Duration.zero)
              .timeout(const Duration(seconds: 4), onTimeout: () => null);
      if (duration != null && duration.inMilliseconds > 0) {
        final targetMs = (duration.inMilliseconds * initialSeekRatio).round();
        await player.seek(Duration(milliseconds: targetMs));
      }
    }

    // Optional strict end-stop guard when clipEnd is passed without clipStart
    if (!isClipped && clipEnd != null) {
      _timingPosSub = player.positionStream.listen((pos) {
        if (audioPlayerType != AudioPlayerType.playingMultible) return;
        if (pos >= clipEnd) {
          audioPlayerType = AudioPlayerType.none;
          unawaited(player.stop());
          final lastFile = _currentPlaylistFiles.isNotEmpty ? _currentPlaylistFiles.first : null;
          if (lastFile?.extra != null) {
            onComplate(Ayah.fromJson(lastFile!.extra), true);
          }
        }
      });
    } else if (_activeTimings.isNotEmpty && _activeTimingAyahByNum.isNotEmpty) {
      _lastTimedAyahNum ??= _activeTimings.first.ayahNumber;
      _timingPosSub = player.positionStream.listen((pos) {
        if (audioPlayerType != AudioPlayerType.playingMultible) return;
        final currentAyahNum = Mp3QuranTimingService.findAyahAtPositionMs(
          _activeTimings,
          pos.inMilliseconds,
        );
        if (currentAyahNum != null &&
            _lastTimedAyahNum != null &&
            currentAyahNum != _lastTimedAyahNum) {
          final prevAyah = _activeTimingAyahByNum[_lastTimedAyahNum!];
          _lastTimedAyahNum = currentAyahNum;
          if (prevAyah != null) {
            onComplate(prevAyah, false);
          }
        }
      });
    }

    _currentIndexSub = player.currentIndexStream.listen((newIndex) {
      if (audioPlayerType != AudioPlayerType.playingMultible) return;
      if (newIndex != null &&
          _lastTrackedIndex != null &&
          newIndex != _lastTrackedIndex &&
          _lastTrackedIndex! < _currentPlaylistFiles.length) {
        final completedFile = _currentPlaylistFiles[_lastTrackedIndex!];
        _lastTrackedIndex = newIndex;
        if (completedFile.extra != null) {
          final completedAyah = Ayah.fromJson(completedFile.extra);
          onComplate(completedAyah, false);
        }
      }
    });

    _playerStateSub = player.playerStateStream.listen((state) {
      if (state.processingState == just_audio.ProcessingState.completed &&
          audioPlayerType == AudioPlayerType.playingMultible) {
        final lastIndex = _lastTrackedIndex ?? (_currentPlaylistFiles.length - 1);
        audioPlayerType = AudioPlayerType.none;
        if (lastIndex >= 0 && lastIndex < _currentPlaylistFiles.length) {
          final completedFile = _currentPlaylistFiles[lastIndex];
          if (completedFile.extra != null) {
            final completedAyah = Ayah.fromJson(completedFile.extra);
            onComplate(completedAyah, true);
          }
        }
      }
    });

    unawaited(player.play());
    return true;
  }

  bool _isSamePlaylist(List<AudioFile> audioFiles) {
    if (_currentPlaylistFiles.length != audioFiles.length) return false;
    for (int i = 0; i < audioFiles.length; i++) {
      if (_currentPlaylistFiles[i].path != audioFiles[i].path) return false;
    }
    return true;
  }

  @override
  Future<bool> togglePlayPauseCurrent() async {
    final player = _playerInstance;
    if (player == null) return false;
    if (isPlaying) {
      await pause();
      return false;
    }
    if (audioPlayerType == AudioPlayerType.multiblePaused) {
      audioPlayerType = AudioPlayerType.playingMultible;
      unawaited(player.play());
      return true;
    }
    if (audioPlayerType == AudioPlayerType.singlePauesed) {
      audioPlayerType = AudioPlayerType.playingSingle;
      unawaited(player.play());
      return true;
    }
    return false;
  }

  @override
  Future<void> seekRelative(Duration delta) async {
    final player = _playerInstance;
    if (player == null) return;
    final duration = player.duration ?? Duration.zero;
    final target = player.position + delta;
    final clamped = target < Duration.zero
        ? Duration.zero
        : (duration > Duration.zero && target > duration ? duration : target);
    await player.seek(clamped);
  }

  @override
  Future<void> skipToNext() async {
    final player = _playerInstance;
    if (player == null) return;
    if (_activeTimings.isNotEmpty) {
      final posMs = player.position.inMilliseconds;
      final currentNum = Mp3QuranTimingService.findAyahAtPositionMs(_activeTimings, posMs) ?? 1;
      final nextStart = Mp3QuranTimingService.findStartMsForAyah(_activeTimings, currentNum + 1);
      if (nextStart != null) {
        await player.seek(Duration(milliseconds: nextStart));
        return;
      }
    }
    if (player.hasNext) {
      await player.seekToNext();
    } else {
      await seekRelative(const Duration(seconds: 10));
    }
  }

  @override
  Future<void> skipToPrevious() async {
    final player = _playerInstance;
    if (player == null) return;
    if (_activeTimings.isNotEmpty) {
      final posMs = player.position.inMilliseconds;
      final currentNum = Mp3QuranTimingService.findAyahAtPositionMs(_activeTimings, posMs) ?? 1;
      final prevNum = (currentNum - 1).clamp(1, currentNum);
      final prevStart = Mp3QuranTimingService.findStartMsForAyah(_activeTimings, prevNum);
      if (prevStart != null) {
        await player.seek(Duration(milliseconds: prevStart));
        return;
      }
    }
    if (player.hasPrevious) {
      await player.seekToPrevious();
    } else {
      await seekRelative(const Duration(seconds: -10));
    }
  }

  @override
  Stream<Duration> get livePositionStream =>
      _playerInstance?.positionStream ?? const Stream<Duration>.empty();

  @override
  Stream<Duration?> get liveDurationStream =>
      _playerInstance?.durationStream ?? const Stream<Duration?>.empty();

  @override
  Future<void> pause() async {
    final player = _playerInstance;
    if (player == null || !isPlaying) return;
    await player.pause();
    if (audioPlayerType == AudioPlayerType.playingSingle) {
      audioPlayerType = AudioPlayerType.singlePauesed;
    } else if (audioPlayerType == AudioPlayerType.playingMultible) {
      audioPlayerType = AudioPlayerType.multiblePaused;
    }
  }

  @override
  Future<void> stopAudio() async {
    await _cancelSubscriptions();
    final player = _playerInstance;
    if (player != null &&
        (player.playing || player.processingState != just_audio.ProcessingState.idle)) {
      await player.stop();
    }
    audioPlayerType = AudioPlayerType.none;
    _currentSinglePath = null;
    _currentPlaylistFiles = [];
    _lastTrackedIndex = null;
    _activeTimings = const [];
    _activeTimingAyahByNum = const {};
    _lastTimedAyahNum = null;
  }

  @override
  Future<AudioStreamModel> streamPosition() async {
    final player = await _ensurePlayer();
    Duration duration = player.duration ?? Duration.zero;
    if (duration == Duration.zero) {
      try {
        final resolved = await player.durationStream
            .firstWhere((d) => d != null && d > Duration.zero)
            .timeout(const Duration(seconds: 3));
        duration = resolved ?? Duration.zero;
      } catch (_) {
        duration = player.duration ?? Duration.zero;
      }
    }

    return AudioStreamModel(
      duration: duration,
      position: player.positionStream,
    );
  }

  String _safeLocalized(String Function(AppStrings) getter, String fallback) {
    try {
      return getter(AppStrings.current);
    } catch (_) {
      return fallback;
    }
  }

  just_audio.AudioSource _buildAudioSource(
    AudioFile file,
    int index, {
    Duration? clipStart,
    Duration? clipEnd,
  }) {
    final defaultTitle = _safeLocalized((s) => s.quran, 'Quran');
    final defaultAppName = _safeLocalized((s) => s.appName, 'Zad-Almumin');
    final mediaTag = MediaItem(
      id: clipStart != null && clipEnd != null
          ? '${file.path}#$index@${clipStart.inMilliseconds}-${clipEnd.inMilliseconds}'
          : '${file.path}#$index',
      title: file.metasTitle.isNotEmpty ? file.metasTitle : defaultTitle,
      artist: file.metasArtist.isNotEmpty ? file.metasArtist : defaultAppName,
      album: file.metasAlbum.isNotEmpty ? file.metasAlbum : defaultAppName,
    );
    final uriSource = (file.path.startsWith('http://') || file.path.startsWith('https://'))
        ? just_audio.AudioSource.uri(Uri.parse(file.path), tag: mediaTag)
        : just_audio.AudioSource.file(file.path, tag: mediaTag);
    if (clipStart != null && clipEnd != null && clipEnd > clipStart) {
      return just_audio.ClippingAudioSource(
        start: clipStart,
        end: clipEnd,
        child: uriSource,
        tag: mediaTag,
      );
    }
    return uriSource;
  }

  Future<void> _cancelSubscriptions() async {
    await _playerStateSub?.cancel();
    _playerStateSub = null;
    await _currentIndexSub?.cancel();
    _currentIndexSub = null;
    await _timingPosSub?.cancel();
    _timingPosSub = null;
  }

  Future<void> dispose() async {
    await _cancelSubscriptions();
    await _playerInstance?.dispose();
    _playerInstance = null;
  }
}
