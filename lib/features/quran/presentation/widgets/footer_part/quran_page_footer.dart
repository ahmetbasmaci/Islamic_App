import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/features/quran/presentation/widgets/mini_audio_player_bar.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/features/shell/presentation/pages/main_shell_page.dart';

class QuranPageFooter extends StatelessWidget {
  const QuranPageFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final navBarTotalHeight = MainShellPage.navBarHeight + bottomInset;

    return BlocBuilder<QuranCubit, QuranState>(
      buildWhen: (prev, curr) =>
          prev.showTopFooterPart != curr.showTopFooterPart ||
          prev.isLoading != curr.isLoading,
      builder: (context, state) {
        final visible = state.showTopFooterPart;

        return IgnorePointer(
          ignoring: !visible,
          child: AnimatedSlide(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            offset: visible ? Offset.zero : const Offset(0, 1.35),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 190),
              opacity: visible ? 1.0 : 0.0,
              child: Padding(
                padding: EdgeInsets.only(bottom: navBarTotalHeight),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const MiniQuranAudioBar(
                      isQuranTab: true,
                      embeddedInQuranFooter: true,
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                      decoration: AppDecorations.quranBottmCard(context),
                      child: const Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          QuranFooterDownloadingProgressPart(),
                          QuranFooterSelectReaderAndSurahParts(),
                          SizedBox(height: 2),
                          QuranFooterButtonsPart(),
                        ],
                      ),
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
