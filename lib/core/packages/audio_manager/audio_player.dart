import 'dart:async';
import 'package:just_audio/just_audio.dart' as just_audio;
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import '../../../features/quran/quran.dart';
import 'audio_manager.dart';

abstract class IAudioPlayer {
  Future<bool> playPauseSingleAudio(AudioFile audioFile, Function onComplate);
  Future<bool> playPauseMultibleAudio(
    List<AudioFile> audioFiles,
    int startAyahIndex,
    Function(Ayah complatedAyah, bool partEnded) onComplate, {
    bool loopPlaylist = false,
    bool loopSingleAyah = false,
  });
  Future<void> pause();
  Future<void> stopAudio();
  Future<AudioStreamModel> streamPosition();
  bool get isPlaying;
}

class AudioPlayer implements IAudioPlayer {
  final just_audio.AudioPlayer _player = just_audio.AudioPlayer();

  AudioPlayerType audioPlayerType = AudioPlayerType.none;
  String? _currentSinglePath;
  List<AudioFile> _currentPlaylistFiles = [];
  StreamSubscription<just_audio.PlayerState>? _playerStateSub;
  StreamSubscription<int?>? _currentIndexSub;
  int? _lastTrackedIndex;

  @override
  bool get isPlaying => audioPlayerType.isPlaying || _player.playing;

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
    if (audioPlayerType == AudioPlayerType.singlePauesed &&
        _currentSinglePath == audioFile.path) {
      audioPlayerType = AudioPlayerType.playingSingle;
      unawaited(_player.play());
      return true;
    }

    await stopAudio();
    _currentSinglePath = audioFile.path;
    audioPlayerType = AudioPlayerType.playingSingle;

    await _player.setLoopMode(just_audio.LoopMode.off);
    await _player.setAudioSource(_buildAudioSource(audioFile.path));

    _playerStateSub = _player.playerStateStream.listen((state) {
      if (state.processingState == just_audio.ProcessingState.completed &&
          audioPlayerType == AudioPlayerType.playingSingle) {
        audioPlayerType = AudioPlayerType.none;
        _currentSinglePath = null;
        onComplate();
      }
    });

    unawaited(_player.play());
    return true;
  }

  @override
  Future<bool> playPauseMultibleAudio(
    List<AudioFile> audioFiles,
    int startAyahIndex,
    Function(Ayah complatedAyah, bool partEnded) onComplate, {
    bool loopPlaylist = false,
    bool loopSingleAyah = false,
  }) async {
    if (audioPlayerType == AudioPlayerType.playingMultible) {
      await pause();
      return false;
    }
    return _playMultiple(
      audioFiles,
      startAyahIndex,
      onComplate,
      loopPlaylist: loopPlaylist,
      loopSingleAyah: loopSingleAyah,
    );
  }

  Future<bool> _playMultiple(
    List<AudioFile> audioFiles,
    int startIndex,
    Function(Ayah complatedAyah, bool partEnded) onComplate, {
    bool loopPlaylist = false,
    bool loopSingleAyah = false,
  }) async {
    if (audioFiles.isEmpty) {
      throw Exception('Audio files list is empty');
    }

    if (audioPlayerType == AudioPlayerType.multiblePaused &&
        _isSamePlaylist(audioFiles)) {
      audioPlayerType = AudioPlayerType.playingMultible;
      unawaited(_player.play());
      return true;
    }

    await stopAudio();
    _currentPlaylistFiles = List<AudioFile>.from(audioFiles);
    final safeStartIndex = startIndex.clamp(0, _currentPlaylistFiles.length - 1);
    _lastTrackedIndex = safeStartIndex;
    audioPlayerType = AudioPlayerType.playingMultible;

    final sources = _currentPlaylistFiles
        .map((file) => _buildAudioSource(file.path))
        .toList();

    final loopMode = loopSingleAyah
        ? just_audio.LoopMode.one
        : (loopPlaylist ? just_audio.LoopMode.all : just_audio.LoopMode.off);
    await _player.setLoopMode(loopMode);
    await _player.setAudioSources(
      sources,
      initialIndex: safeStartIndex,
    );

    _currentIndexSub = _player.currentIndexStream.listen((newIndex) {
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

    _playerStateSub = _player.playerStateStream.listen((state) {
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

    unawaited(_player.play());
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
  Future<void> pause() async {
    if (!isPlaying) return;
    await _player.pause();
    if (audioPlayerType == AudioPlayerType.playingSingle) {
      audioPlayerType = AudioPlayerType.singlePauesed;
    } else if (audioPlayerType == AudioPlayerType.playingMultible) {
      audioPlayerType = AudioPlayerType.multiblePaused;
    }
  }

  @override
  Future<void> stopAudio() async {
    await _cancelSubscriptions();
    if (_player.playing || _player.processingState != just_audio.ProcessingState.idle) {
      await _player.stop();
    }
    audioPlayerType = AudioPlayerType.none;
    _currentSinglePath = null;
    _currentPlaylistFiles = [];
    _lastTrackedIndex = null;
  }

  @override
  Future<AudioStreamModel> streamPosition() async {
    Duration duration = _player.duration ?? Duration.zero;
    if (duration == Duration.zero) {
      try {
        final resolved = await _player.durationStream
            .firstWhere((d) => d != null && d > Duration.zero)
            .timeout(const Duration(seconds: 3));
        duration = resolved ?? Duration.zero;
      } catch (_) {
        duration = _player.duration ?? Duration.zero;
      }
    }

    return AudioStreamModel(
      duration: duration,
      position: _player.positionStream,
    );
  }

  just_audio.AudioSource _buildAudioSource(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return just_audio.AudioSource.uri(Uri.parse(pathOrUrl));
    }
    return just_audio.AudioSource.file(pathOrUrl);
  }

  Future<void> _cancelSubscriptions() async {
    await _playerStateSub?.cancel();
    _playerStateSub = null;
    await _currentIndexSub?.cancel();
    _currentIndexSub = null;
  }

  Future<void> dispose() async {
    await _cancelSubscriptions();
    await _player.dispose();
  }
}
