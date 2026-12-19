import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/features/shell/presentation/pages/main_shell_page.dart';
import 'package:zad_almumin/features/tafseer/tafseer.dart';
import '../../../quran.dart';

class QuranTafseerPart extends StatelessWidget {
  final List<Ayah> ayahs;
  const QuranTafseerPart({super.key, required this.ayahs});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final primary = context.themeColors.primary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;

    final s = AppStrings.of(context);
    final tafseerCubit = context.watch<TafseerCubit>();
    final hasCustomTafseer = tafseerCubit.state.tafseerDataModel.surahs.isNotEmpty;
    final selectedId = tafseerCubit.selectedTafseerId;
    final matchingBooks = tafseerCubit.state.tafseerModels.where((m) => m.id == selectedId);
    final activeTafseerLabel = hasCustomTafseer && matchingBooks.isNotEmpty
        ? matchingBooks.first.name
        : s.quranOfflineJalalaynLabel;

    final visibleAyahs = ayahs.where((a) => !a.isBasmalah || a.surahNumber == 1).toList();

    return Scrollbar(
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(
          0,
          4,
          0,
          MainShellPage.navBarHeight + bottomInset + 24,
        ),
        itemCount: visibleAyahs.length + 1,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index == 0) {
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: context.isDark ? 0.16 : 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: primary.withValues(alpha: 0.22)),
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: s.quranBackToMushaf,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                    icon: Icon(Icons.arrow_back_rounded, size: 20, color: primary),
                    onPressed: () => context.read<QuranCubit>().changeShowTafseerPage(),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      activeTafseerLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    ),
                    onPressed: () => NavigatorHelper.pushNamed(AppRoutes.tafseer),
                    child: Text(s.quranChangeTafseer),
                  ),
                ],
              ),
            );
          }

          final ayah = visibleAyahs[index - 1];
          final customText = QuranTafseerWidget.getTafseerText(context, ayah);

          return Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.11),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        s.quranSurahAyahLabel(
                          ayah.surahName.removeTashkil.trim(),
                          context.isArabicLang ? ayah.number.arabicNumber : '${ayah.number}',
                        ),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  ayah.text.trim(),
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: AppFonts.kfgqpcHafs.name,
                    fontSize: 21,
                    height: 1.7,
                    color: onBg,
                  ),
                ),
                const Divider(height: 16),
                if (customText.isNotEmpty)
                  Text(
                    customText,
                    textDirection: TextDirection.rtl,
                    textAlign: TextAlign.justify,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.65,
                      color: onBg.withValues(alpha: 0.86),
                    ),
                  )
                else
                  FutureBuilder<String?>(
                    future: context
                        .read<MushafQiraatCubit>()
                        .getOfflineMuyassarTafseer(ayah.surahNumber, ayah.number),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const SizedBox(
                          height: 18,
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 1.8),
                            ),
                          ),
                        );
                      }
                      final jalalayn = snapshot.data ?? '';
                      if (jalalayn.isEmpty) return const SizedBox.shrink();
                      return Text(
                        jalalayn,
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.justify,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.65,
                          color: onBg.withValues(alpha: 0.86),
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
