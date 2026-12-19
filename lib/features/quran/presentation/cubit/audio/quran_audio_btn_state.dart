part of 'quran_audio_btn_cubit.dart';

abstract class QuranAudioButtonState extends Equatable {
  const QuranAudioButtonState();

  @override
  List<Object> get props => [];
}

class QuranAudioButtonPausingState extends QuranAudioButtonState {}
class QuranAudioButtonStopedState extends QuranAudioButtonState {}

class QuranAudioButtonPlayingState extends QuranAudioButtonState {
  final int? activeAyahKey;
  const QuranAudioButtonPlayingState({this.activeAyahKey});

  @override
  List<Object> get props => [activeAyahKey ?? -1];
}

class QuranAudioButtonFieldState extends QuranAudioButtonState {
  final String message;
  const QuranAudioButtonFieldState(this.message);
  @override
  List<Object> get props => [];
}

class QuranAudioButtonLoadingState extends QuranAudioButtonState {
  final double downloadValue;

  QuranAudioButtonLoadingState({required this.downloadValue});

  @override
  List<Object> get props => [downloadValue];
}
