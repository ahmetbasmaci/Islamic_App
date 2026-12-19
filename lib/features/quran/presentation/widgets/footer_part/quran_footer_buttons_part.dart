import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/core/widget/buttons/audio_play_pause_button.dart';
import '../../../../../core/helpers/dialogs_helper.dart';
import '../../../quran.dart';

class QuranFooterButtonsPart extends StatelessWidget {
  const QuranFooterButtonsPart({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: <Widget>[
        _recitationSettingsButton(context),
        _audioControlsCluster(context),
        _switchQuranTafseerButton(context),
      ],
    );
  }

  /// Play/Pause button paired with a Stop button that only appears when audio
  /// is actively playing, paused, or loading (hidden when stopped/idle).
  Widget _audioControlsCluster(BuildContext context) {
    final primary = context.themeColors.primary;
    final errorColor = context.themeColors.error;

    return BlocBuilder<QuranAudioButtonCubit, QuranAudioButtonState>(
      builder: (context, buttonState) {
        final isAudioSessionActive = buttonState is QuranAudioButtonPlayingState ||
            buttonState is QuranAudioButtonPausingState ||
            buttonState is QuranAudioButtonLoadingState;

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              decoration: BoxDecoration(
                color: primary.withValues(alpha: isAudioSessionActive ? 0.16 : 0.09),
                shape: BoxShape.circle,
              ),
              child: const AudioPlayPauseButton.multible(),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: isAudioSessionActive
                  ? Padding(
                      padding: const EdgeInsetsDirectional.only(start: 8),
                      child: Tooltip(
                        message: 'إيقاف التلاوة',
                        child: Container(
                          decoration: BoxDecoration(
                            color: errorColor.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.stop_rounded, color: errorColor, size: 22),
                            onPressed: () {
                              context.read<QuranAudioButtonCubit>().stop();
                            },
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        );
      },
    );
  }

  Widget _switchQuranTafseerButton(BuildContext context) {
    final primary = context.themeColors.primary;

    return BlocBuilder<QuranCubit, QuranState>(
      buildWhen: (prev, curr) => prev.showTafseerPage != curr.showTafseerPage,
      builder: (context, state) {
        final isTafseer = state.showTafseerPage;
        return Tooltip(
          message: isTafseer ? 'العودة لعرض المصحف' : 'تفسير الصفحة',
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => context.read<QuranCubit>().changeShowTafseerPage(),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: isTafseer
                    ? primary.withValues(alpha: 0.16)
                    : primary.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isTafseer
                      ? primary.withValues(alpha: 0.45)
                      : primary.withValues(alpha: 0.14),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isTafseer ? Icons.menu_book_rounded : Icons.auto_stories_outlined,
                    size: 18,
                    color: primary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isTafseer ? 'المصحف' : 'التفسير',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _recitationSettingsButton(BuildContext context) {
    final primary = context.themeColors.primary;

    return Tooltip(
      message: 'إعدادات القراءة والتلاوة',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () async => showResitationSettingsDialog(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: primary.withValues(alpha: 0.14)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.graphic_eq_rounded, size: 18, color: primary),
              const SizedBox(width: 5),
              Text(
                'إعدادات التلاوة',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void showResitationSettingsDialog(BuildContext context) {
    DialogsHelper.showCostumDialog(
      context: context,
      title: Text('إعدادات القراءة والتلاوة', style: AppStyles.bodyMediumBold(context)),
      child: const QuranFooterResitationSettingsBody(),
    );
  }
}
