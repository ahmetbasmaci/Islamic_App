import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/widget/progress_indicator/progress_indicator.dart';

import '../../../../core/utils/enums/enums.dart';
import '../../../../core/utils/resources/resources.dart';
import '../../../../src/injection_container.dart';
import '../../tafseer.dart';

class TafseersListItem extends StatelessWidget {
  final TafseerManagerModel tafseerModel;
  const TafseersListItem({super.key, required this.tafseerModel});

  @override
  Widget build(BuildContext context) {
    bool itemSelected = context.read<TafseerCubit>().selectedTafseerId == tafseerModel.id;
    final isEmbeddedDefault =
        tafseerModel.id == SelectedTafseerIdModel.defaultArabicTafseerId;

    return ListTile(
      tileColor: Colors.transparent,
      title: Text("${tafseerModel.name} - ${tafseerModel.bookName}"),
      subtitle: Text(
        isEmbeddedDefault
            ? AppStrings.of(context).quranTafseerEmbeddedDefault(tafseerModel.author)
            : tafseerModel.author,
      ),
      selected: itemSelected,
      onTap: tafseerModel.downloadState == DownloadState.downloaded
          ? () => context.read<TafseerCubit>().selectTafseer(tafseerModel)
          : null,
      trailing: _downloadButton(context, tafseerModel),
    );
  }

  Widget _downloadButton(BuildContext context, TafseerManagerModel tafseerModel) {
    return BlocProvider(
      create: (context) => GetItManager.instance.tafseerDownloadCubit,
      child: BlocConsumer<TafseerDownloadCubit, TafseerDownloadState>(
        listener: (context, state) {
          if (state is TafseerDownloadErrorState) {
            ToatsHelper.showError(state.message);
          }
        },
        builder: (context, state) {
          return IconButton(
            icon: _downlaodButtonIcon(context, state, tafseerModel),
            onPressed: tafseerModel.downloadState == DownloadState.notDownloaded
                ? () => context.read<TafseerDownloadCubit>().downlaodTafseer(tafseerModel)
                : null,
          );
        },
      ),
    );
  }

  Widget _downlaodButtonIcon(
    BuildContext context,
    TafseerDownloadState state,
    TafseerManagerModel tafseerModel,
  ) {
    //downloaded
    if (tafseerModel.downloadState == DownloadState.downloaded) return AppIcons.downlaodDone;

    //donwloading
    if (state is TafseerDownloadDownloadingState && tafseerModel == state.tafseerManagerModel) {
      return DownloadCircularProgressIndicator(
        downloadValue: state.progress,
      );
    }

    //not downloaded
    return AppIcons.downlaod;
  }
}
