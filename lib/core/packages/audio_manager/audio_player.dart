import 'dart:async';
import 'package:just_audio/just_audio.dart' as just_audio;
import 'package:just_audio_background/just_audio_background.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import '../../../features/quran/quran.dart';
import 'audio_manager.dart';
import 'background_audio_bootstrap.dart';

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
  just_audio.AudioPlayer? _playerInstance;

  AudioPlayerType audioPlayerType = AudioPlayerType.none;
  String? _currentSinglePath;
  List<AudioFile> _currentPlaylistFiles = [];
  StreamSubscription<just_audio.PlayerState>? _playerStateSub;
  StreamSubscription<int?>? _currentIndexSub;
  int? _lastTrackedIndex;

  Future<just_audio.AudioPlayer> _ensurePlayer() async {
    if (_playerInstance != null) return _playerInstance!;
    await BackgroundAudioBootstrap.ensureInitialized();
    _playerInstance = just_audio.AudioPlayer();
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

    final player = await _ensurePlayer();

    if (audioPlayerType == AudioPlayerType.multiblePaused &&
        _isSamePlaylist(audioFiles)) {
      audioPlayerType = AudioPlayerType.playingMultible;
      unawaited(player.play());
      return true;
    }

    await stopAudio();
    _currentPlaylistFiles = List<AudioFile>.from(audioFiles);
    final safeStartIndex = startIndex.clamp(0, _currentPlaylistFiles.length - 1);
    _lastTrackedIndex = safeStartIndex;
    audioPlayerType = AudioPlayerType.playingMultible;

    final sources = List<just_audio.AudioSource>.generate(
      _currentPlaylistFiles.length,
      (i) => _buildAudioSource(_currentPlaylistFiles[i], i),
    );

    final loopMode = loopSingleAyah
        ? just_audio.LoopMode.one
        : (loopPlaylist ? just_audio.LoopMode.all : just_audio.LoopMode.off);
    await player.setLoopMode(loopMode);
    await player.setAudioSources(
      sources,
      initialIndex: safeStartIndex,
    );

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

  just_audio.AudioSource _buildAudioSource(AudioFile file, int index) {
    final mediaTag = MediaItem(
      id: '${file.path}#$index',
      title: file.metasTitle.isNotEmpty ? file.metasTitle : 'القرآن الكريم',
      artist: file.metasArtist.isNotEmpty ? file.metasArtist : 'زاد المؤمن',
      album: file.metasAlbum.isNotEmpty ? 'الآية ${file.metasAlbum}' : 'زاد المؤمن',
    );
    if (file.path.startsWith('http://') || file.path.startsWith('https://')) {
      return just_audio.AudioSource.uri(Uri.parse(file.path), tag: mediaTag);
    }
    return just_audio.AudioSource.file(file.path, tag: mediaTag);
  }

  Future<void> _cancelSubscriptions() async {
    await _playerStateSub?.cancel();
    _playerStateSub = null;
    await _currentIndexSub?.cancel();
    _currentIndexSub = null;
  }

  Future<void> dispose() async {
    await _cancelSubscriptions();
    await _playerInstance?.dispose();
    _playerInstance = null;
  }
}
