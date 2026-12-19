import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/features/tafseer/presentation/cubit/tafseer/tafseer_cubit.dart';
import '../../../../../core/utils/resources/resources.dart';
import '../../../quran.dart';

class QuranTafseerWidget extends WidgetSpan {
  final BuildContext context;
  final Ayah ayah;
  QuranTafseerWidget({required this.context, required this.ayah})
      : super(
          child: body(context, ayah),
        );

  static Widget body(BuildContext context, Ayah ayah) {
    final downloadedText = getTafseerText(context, ayah);
    if (downloadedText.isNotEmpty) {
      return _buildBox(context, downloadedText);
    }

    return FutureBuilder<String?>(
      future: context
          .read<MushafQiraatCubit>()
          .getOfflineMuyassarTafseer(ayah.surahNumber, ayah.number),
      builder: (context, snapshot) {
        final fallbackText = snapshot.data ?? '';
        if (fallbackText.isEmpty) return const SizedBox.shrink();
        return _buildBox(context, fallbackText);
      },
    );
  }

  static Widget _buildBox(BuildContext context, String tafseerText) {
    return Container(
      width: double.maxFinite,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppSizes.cardRadius),
        color: context.themeColors.primary.withValues(alpha: .15),
      ),
      padding: EdgeInsets.all(AppSizes.cardPadding),
      margin: EdgeInsets.symmetric(vertical: AppSizes.screenPadding),
      child: Text(
        tafseerText,
        textAlign: TextAlign.justify,
        style: AppStyles.quran(context),
      ),
    );
  }

  static String getTafseerText(BuildContext context, Ayah ayah) {
    final result = context.read<TafseerCubit>().state.tafseerDataModel;
    final surahMatches = result.surahs.where((x) => x.surahNumber == ayah.surahNumber);
    if (surahMatches.isEmpty) return '';
    final ayahMatches = surahMatches.first.ayahsTafseer.where((x) => x.ayahNumber == ayah.number);
    if (ayahMatches.isEmpty) return '';
    return ayahMatches.first.tafseerText;
  }
}
