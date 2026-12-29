import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/services/mp3quran_timing_service.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/src/injection_container.dart';

/// Persistent floating mini audio player visible across app tabs whenever
/// Quran recitation is playing, paused, or loading.
/// On the Quran tab it is docked inside [QuranPageFooter] directly above the
/// footer card so all bottom controls appear and hide together without
/// resizing the 15-line Mushaf page.
class MiniQuranAudioBar extends StatelessWidget {
  const MiniQuranAudioBar({
    super.key,
    required this.isQuranTab,
    this.embeddedInQuranFooter = false,
  });

  final bool isQuranTab;
  final bool embeddedInQuranFooter;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranAudioButtonCubit, QuranAudioButtonState>(
      builder: (context, audioState) {
        final isActive = audioState is QuranAudioButtonPlayingState ||
            audioState is QuranAudioButtonPausingState ||
            audioState is QuranAudioButtonLoadingState;

        final visible = isActive && (embeddedInQuranFooter || !isQuranTab);
        if (!visible) return const SizedBox.shrink();

        final cubit = context.read<QuranAudioButtonCubit>();
        final activeAyah = cubit.activeAyah;
        final activeReader =
            cubit.activeReader ?? context.read<QuranReaderCubit>().state.selectedQuranReader;
        final isPlaying = audioState is QuranAudioButtonPlayingState;
        final isLoading = audioState is QuranAudioButtonLoadingState;

        final isDark = context.isDark;
        final surface = AppThemes.cardSurface(context.theme.brightness);
        final border = AppThemes.hairlineBorder(context.theme.brightness);
        final primary = context.themeColors.primary;
        final onSurface = context.themeColors.onBackground;
        final s = AppStrings.of(context);

        final rawSurahName = activeAyah != null
            ? activeAyah.surahName.removeTashkil.trim()
            : '';
        final bareSurahName = rawSurahName.startsWith('سورة ')
            ? rawSurahName.substring(5).trim()
            : rawSurahName;
        final surahTitle = activeAyah != null
            ? s.quranSurahAyahLabel(
                s.quranSurahPrefix(bareSurahName),
                context.isArabicLang ? activeAyah.number.arabicNumber : '${activeAyah.number}',
              )
            : s.quranRecitationChannelName;
        final readerLabel = activeReader.translatedName;
        final hasAyahSkip = !activeReader.isSurahLevelAudio ||
            Mp3QuranTimingService.hasExactAyahTiming(activeReader);

        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Material(
              color: Colors.transparent,
              child: Container(
                decoration: BoxDecoration(
                  color: surface.withValues(alpha: isDark ? 0.96 : 0.98),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: primary.withValues(alpha: isDark ? 0.32 : 0.22),
                    width: 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(17),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 7, 8, 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  if (!isQuranTab) {
                                    context.go(AppRoutes.quran.path);
                                  }
                                  if (activeAyah != null && activeAyah.page > 0) {
                                    final quranCubit = context.read<QuranCubit>();
                                    quranCubit.updateSelectedAyah(activeAyah);
                                    quranCubit.goToPage(activeAyah.page - 1);
                                  }
                                },
                                child: Row(
                                  children: [
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: primary.withValues(alpha: isDark ? 0.22 : 0.12),
                                        borderRadius: BorderRadius.circular(11),
                                      ),
                                      child: Icon(
                                        isPlaying
                                            ? Icons.graphic_eq_rounded
                                            : Icons.menu_book_rounded,
                                        size: 19,
                                        color: primary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            surahTitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                              color: onSurface,
                                            ),
                                          ),
                                          Text(
                                            readerLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: onSurface.withValues(alpha: 0.65),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 2),
                            _MiniSpeedPill(
                              primary: primary,
                              onSurface: onSurface,
                              tooltip: s.quranPlaybackSpeedTooltip,
                            ),
                            _MiniIconButton(
                              icon: hasAyahSkip
                                  ? Icons.skip_next_rounded
                                  : Icons.replay_10_rounded,
                              tooltip: hasAyahSkip ? s.quranPreviousAyah : s.quranRewind10s,
                              color: onSurface.withValues(alpha: 0.78),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                cubit.skipPrevious();
                              },
                            ),
                            Container(
                              width: 38,
                              height: 38,
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: primary,
                                shape: BoxShape.circle,
                              ),
                              child: isLoading
                                  ? const Padding(
                                      padding: EdgeInsets.all(9),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                      ),
                                    )
                                  : IconButton(
                                      padding: EdgeInsets.zero,
                                      iconSize: 22,
                                      color: Colors.white,
                                      icon: Icon(
                                        isPlaying
                                            ? Icons.pause_rounded
                                            : Icons.play_arrow_rounded,
                                      ),
                                      onPressed: () {
                                        HapticFeedback.lightImpact();
                                        cubit.toggleCurrentPlayback();
                                      },
                                    ),
                            ),
                            _MiniIconButton(
                              icon: hasAyahSkip
                                  ? Icons.skip_previous_rounded
                                  : Icons.forward_10_rounded,
                              tooltip: hasAyahSkip ? s.quranNextAyah : s.quranForward10s,
                              color: onSurface.withValues(alpha: 0.78),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                cubit.skipNext();
                              },
                            ),
                            _MiniIconButton(
                              icon: Icons.close_rounded,
                              tooltip: s.quranStopRecitation,
                              color: onSurface.withValues(alpha: 0.65),
                              onTap: () {
                                HapticFeedback.lightImpact();
                                cubit.stop();
                              },
                            ),
                          ],
                        ),
                      ),
                      _LiveAudioProgressStrip(
                        primary: primary,
                        trackColor: border,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        );
      },
    );
  }
}

class _MiniSpeedPill extends StatelessWidget {
  const _MiniSpeedPill({
    required this.primary,
    required this.onSurface,
    required this.tooltip,
  });

  final Color primary;
  final Color onSurface;
  final String tooltip;

  static String formatSpeed(double speed) {
    if ((speed - speed.roundToDouble()).abs() < 0.005) {
      return '${speed.toInt()}x';
    }
    final text = speed.toStringAsFixed(2);
    return '${text.endsWith('0') ? text.substring(0, text.length - 1) : text}x';
  }

  @override
  Widget build(BuildContext context) {
    final audioPlayer = GetItManager.instance.audioPlayer;
    return ValueListenableBuilder<double>(
      valueListenable: audioPlayer.playbackSpeedListenable,
      builder: (context, speed, _) {
        final isFast = speed > 1.01;
        return Tooltip(
          message: tooltip,
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () {
              HapticFeedback.selectionClick();
              audioPlayer.cyclePlaybackSpeed();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: isFast
                    ? primary.withValues(alpha: 0.16)
                    : onSurface.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isFast
                      ? primary.withValues(alpha: 0.45)
                      : onSurface.withValues(alpha: 0.14),
                ),
              ),
              child: Text(
                formatSpeed(speed),
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: isFast ? primary : onSurface.withValues(alpha: 0.78),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniIconButton extends StatelessWidget {
  const _MiniIconButton({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 36,
      child: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 20,
        tooltip: tooltip,
        color: color,
        icon: Icon(icon),
        onPressed: onTap,
      ),
    );
  }
}

class _LiveAudioProgressStrip extends StatelessWidget {
  const _LiveAudioProgressStrip({
    required this.primary,
    required this.trackColor,
  });

  final Color primary;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    final player = GetItManager.instance.audioPlayer;
    return StreamBuilder<Duration?>(
      stream: player.liveDurationStream,
      builder: (context, durationSnap) {
        final totalMs = durationSnap.data?.inMilliseconds ?? 0;
        return StreamBuilder<Duration>(
          stream: player.livePositionStream,
          builder: (context, positionSnap) {
            final posMs = positionSnap.data?.inMilliseconds ?? 0;
            final ratio = totalMs > 0 ? (posMs / totalMs).clamp(0.0, 1.0) : 0.0;
            return LinearProgressIndicator(
              value: ratio,
              minHeight: 3,
              backgroundColor: trackColor,
              valueColor: AlwaysStoppedAnimation<Color>(primary),
            );
          },
        );
      },
    );
  }
}
