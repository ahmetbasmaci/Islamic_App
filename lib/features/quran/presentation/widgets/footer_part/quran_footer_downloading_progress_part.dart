import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/widget/progress_indicator/app_linear_progress_indicator.dart';
import '../../../../../core/utils/resources/resources.dart';
import '../../../quran.dart';

class QuranFooterDownloadingProgressPart extends StatelessWidget {
  const QuranFooterDownloadingProgressPart({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      buildWhen: (prev, curr) =>
          prev.isLoading != curr.isLoading ||
          prev.downloadProgress != curr.downloadProgress,
      builder: (context, state) {
        if (!state.isLoading) return const SizedBox.shrink();
        final progress = state.downloadProgress;
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: AppLinearProgressIndicator(
                  value: progress <= 0 ? 0 : (progress / 100).clamp(0.0, 1.0),
                ),
              ),
              const SizedBox(width: 8),
              Text('${progress.toStringAsFixed(0)}%'),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  context.read<QuranAudioButtonCubit>().stop();
                },
                icon: AppIcons.close,
              ),
            ],
          ),
        );
      },
    );
  }
}
