import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/packages/audio_manager/audio_player.dart';
import 'package:zad_almumin/src/injection_container.dart';
import '../../../../quran.dart';

class QuranFooterResitationSettingsSelectRepeat extends StatelessWidget {
  const QuranFooterResitationSettingsSelectRepeat({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      builder: (context, state) {
        final s = AppStrings.of(context);
        final primary = context.themeColors.primary;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPlaybackSpeedSelector(context, s, primary),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.repeat_rounded, size: 17, color: primary),
                  const SizedBox(width: 6),
                  Text(
                    s.quranMemorizationRepeatTitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: context.themeColors.onBackground,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildRepeatRow(
                context: context,
                label: s.quranRepeatAyah,
                count: state.resitationSettings.repeetAyahCount,
                isUnlimited: state.resitationSettings.isUnlimitRepeatAyah,
                onIncrease: () =>
                    context.read<QuranCubit>().updateResitationSettingsInecreaseRepeatAyahCount(),
                onDecrease: () {
                  if (state.resitationSettings.repeetAyahCount > 1) {
                    context.read<QuranCubit>().updateResitationSettingsDecreaseRepeatAyahCount();
                  }
                },
                onToggleUnlimited: (v) =>
                    context.read<QuranCubit>().updateResitationSettingsUnlimitedRepeatAyah(v),
              ),
              const SizedBox(height: 8),
              _buildRepeatRow(
                context: context,
                label: s.quranRepeatRange,
                count: state.resitationSettings.repeetAllCount,
                isUnlimited: state.resitationSettings.isUnlimitRepeatAll,
                onIncrease: () =>
                    context.read<QuranCubit>().updateResitationSettingsInecreaseRepeatAllCount(),
                onDecrease: () {
                  if (state.resitationSettings.repeetAllCount > 1) {
                    context.read<QuranCubit>().updateResitationSettingsDecreaseRepeatAllCount();
                  }
                },
                onToggleUnlimited: (v) =>
                    context.read<QuranCubit>().updateResitationSettingsUnlimitedRepeatAll(v),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPlaybackSpeedSelector(
    BuildContext context,
    AppStrings s,
    Color primary,
  ) {
    final audioPlayer = GetItManager.instance.audioPlayer;
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;

    String formatSpeed(double speed) {
      if ((speed - speed.roundToDouble()).abs() < 0.005) {
        return '${speed.toInt()}x';
      }
      final text = speed.toStringAsFixed(2);
      return '${text.endsWith('0') ? text.substring(0, text.length - 1) : text}x';
    }

    return ValueListenableBuilder<double>(
      valueListenable: audioPlayer.playbackSpeedListenable,
      builder: (context, currentSpeed, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.speed_rounded, size: 17, color: primary),
                const SizedBox(width: 6),
                Text(
                  s.quranPlaybackSpeedTitle,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: onBg,
                  ),
                ),
                const Spacer(),
                Text(
                  formatSpeed(currentSpeed),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: IAudioPlayer.speedPresets.map((speed) {
                final selected = (currentSpeed - speed).abs() < 0.01;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        audioPlayer.setPlaybackSpeed(speed);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(vertical: 7),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: selected ? primary : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: selected ? primary : border,
                          ),
                        ),
                        child: Text(
                          formatSpeed(speed),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: selected ? Colors.white : onBg.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        );
      },
    );
  }

  Widget _buildRepeatRow({
    required BuildContext context,
    required String label,
    required int count,
    required bool isUnlimited,
    required VoidCallback onIncrease,
    required VoidCallback onDecrease,
    required ValueChanged<bool> onToggleUnlimited,
  }) {
    final primary = context.themeColors.primary;
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: onBg.withValues(alpha: 0.85),
            ),
          ),
        ),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: isUnlimited ? 0.45 : 1.0,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _stepBtn(
                  icon: Icons.remove_rounded,
                  enabled: !isUnlimited && count > 1,
                  onTap: onDecrease,
                ),
                SizedBox(
                  width: 34,
                  child: Text(
                    isUnlimited ? '∞' : count.arabicNumber,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: primary,
                    ),
                  ),
                ),
                _stepBtn(
                  icon: Icons.add_rounded,
                  enabled: !isUnlimited && count < 25,
                  onTap: onIncrease,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () {
            HapticFeedback.selectionClick();
            onToggleUnlimited(!isUnlimited);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isUnlimited
                  ? primary.withValues(alpha: 0.16)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isUnlimited ? primary : border,
              ),
            ),
            child: Text(
              AppStrings.of(context).quranUnlimited,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isUnlimited ? primary : onBg.withValues(alpha: 0.65),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _stepBtn({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 32,
      height: 32,
      child: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 18,
        onPressed: enabled
            ? () {
                HapticFeedback.selectionClick();
                onTap();
              }
            : null,
        icon: Icon(icon),
      ),
    );
  }
}
