import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../quran.dart';

class QuranEndDrawerPagesTitles extends StatelessWidget {
  const QuranEndDrawerPagesTitles({super.key});

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    return BlocBuilder<QuranCubit, QuranState>(
      buildWhen: (prev, curr) =>
          prev.markedPages.length != curr.markedPages.length ||
          prev.markedAyahs.length != curr.markedAyahs.length,
      builder: (context, quranState) {
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
          ),
          child: Row(
            children: <Widget>[
              QuranEndDrawerPageCategoryHeaderItem(
                title: AppStrings.of(context).pages,
                icon: const Icon(Icons.bookmark_rounded),
                count: quranState.markedPages.length,
                index: 0,
              ),
              const SizedBox(width: 4),
              QuranEndDrawerPageCategoryHeaderItem(
                title: AppStrings.of(context).ayahs,
                icon: const Icon(Icons.format_quote_rounded),
                count: quranState.markedAyahs.length,
                index: 1,
              ),
            ],
          ),
        );
      },
    );
  }
}
