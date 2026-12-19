import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/features/quran/quran.dart';

/// Instant (<5ms) SQLite FTS5 search across embedded offline Tafseer Al-Muyassar
/// and Quran ayahs.
class QuranSearchTafseerFtsResult extends StatelessWidget {
  const QuranSearchTafseerFtsResult({
    super.key,
    required this.query,
  });

  final String query;

  String _fmtNum(BuildContext context, int n) =>
      context.isArabicLang ? n.arabicNumber : '$n';

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final trimmed = query.trim();
    if (trimmed.length < 2) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Text(
          s.quranSearchTafseerMinChars,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: context.themeColors.onBackground.withValues(alpha: 0.6),
          ),
        ),
      );
    }

    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    return FutureBuilder<List<OfflineTafseerSearchHit>>(
      future: context.read<MushafQiraatCubit>().searchOfflineTafseerFts(
            trimmed,
            tafseerOnly: true,
          ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))),
          );
        }

        final hits = snapshot.data ?? const <OfflineTafseerSearchHit>[];
        if (hits.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
            child: Text(
              s.quranNoTafseerSearchResults,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13.5,
                color: context.themeColors.onBackground.withValues(alpha: 0.6),
              ),
            ),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.bolt_rounded, size: 18, color: secondary),
                  const SizedBox(width: 6),
                  Text(
                    s.quranSearchTafseerHeader(_fmtNum(context, hits.length)),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ],
              ),
            ),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: hits.length > 25 ? 25 : hits.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final hit = hits[index];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    final quranCubit = context.read<QuranCubit>();
                    final ayah = quranCubit.getAyah(hit.surahNumber, hit.ayahNumber);
                    NavigatorHelper.pop(context);
                    if (ayah.number > 0) {
                      quranCubit.updateSelectedAyah(ayah);
                    }
                    quranCubit.goToPage(hit.page - 1);
                  },
                  child: Container(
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
                            Text(
                              s.quranSurahAyahLabel(
                                s.quranSurahPrefix(hit.surahNameAr),
                                _fmtNum(context, hit.ayahNumber),
                              ),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                s.quranPageShortBadge(_fmtNum(context, hit.page)),
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        buildHighlightedArabicRichText(
                          text: hit.tafseerText,
                          query: trimmed,
                          baseStyle: TextStyle(
                            fontSize: 13.5,
                            height: 1.55,
                            color: context.themeColors.onBackground.withValues(alpha: 0.86),
                          ),
                          highlightColor: secondary,
                          maxLines: 3,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
        );
      },
    );
  }
}
