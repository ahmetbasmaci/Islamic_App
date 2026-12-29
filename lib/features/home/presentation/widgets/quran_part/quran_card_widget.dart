import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/core/widget/buttons/copy_button.dart';
import 'package:zad_almumin/core/widget/buttons/share_button.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_models.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_sheet.dart';
import 'package:zad_almumin/features/favorite_button/presentation/widgets/favorite_button.dart';
import 'package:zad_almumin/src/injection_container.dart';
import '../../../home.dart';

class QuranCardWidget extends StatelessWidget {
  final QuranCardModel quranCardModel;
  final bool fromFavoritePage;
  final VoidCallback? onReferesh;

  const QuranCardWidget({
    super.key,
    required this.quranCardModel,
    required this.onReferesh,
  }) : fromFavoritePage = false;

  const QuranCardWidget.fromFavorite({
    super.key,
    required this.quranCardModel,
  })  : fromFavoritePage = true,
        onReferesh = null;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isAr = context.isArabicLang;
    final isDark = context.isDark;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final onBg = context.themeColors.onBackground;

    final cleanSurah = quranCardModel.surahName.removeTashkil.trim();
    final rawSurahName = cleanSurah.startsWith('سورة')
        ? cleanSurah.substring('سورة'.length).trim()
        : cleanSurah;
    final surahLabel = strings.appSurahWithName(rawSurahName);
    final formattedAyah = isAr
        ? quranCardModel.ayahNumber.arabicNumber
        : quranCardModel.ayahNumber.toString();
    final formattedJuz = isAr
        ? quranCardModel.juz.arabicNumber
        : quranCardModel.juz.toString();

    return BlocProvider(
      create: (context) => GetItManager.instance.homeQuranAudioProgressCubit,
      child: BlocConsumer<HomeQuranAudioProgressCubit, HomeQuranAudioProgressState>(
        listener: (context, state) {
          if (state is HomeQuranAudioProgressErrorState) {
            ToatsHelper.showError(state.message);
          }
        },
        builder: (context, progressState) {
          final hasDuration = progressState.duration.inMilliseconds > 0;
          final progress = hasDuration
              ? (progressState.position.inMilliseconds / progressState.duration.inMilliseconds)
                  .clamp(0.0, 1.0)
              : 0.0;

          return Container(
            margin: fromFavoritePage
                ? EdgeInsets.zero
                : const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.24 : 0.045),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(19),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Compact Header Row: Ayah badge + Surah info + Single-Ayah Audio Play + Refresh
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 10, 14, 0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: isDark ? 0.2 : 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.menu_book_rounded, size: 14, color: primary),
                              const SizedBox(width: 5),
                              Text(
                                strings.appHomeAyahOfDay,
                                style: TextStyle(
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w800,
                                  color: primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '$surahLabel • $formattedAyah',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.2,
                              fontWeight: FontWeight.w600,
                              color: onBg.withValues(alpha: 0.64),
                            ),
                          ),
                        ),
                        const AudioBtnHomeQuranCard(),
                        if (!fromFavoritePage && onReferesh != null)
                          IconButton(
                            tooltip: strings.appHomeAnotherAyah,
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.refresh_rounded, size: 20, color: primary),
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              onReferesh!();
                            },
                          ),
                      ],
                    ),
                  ),

                  // Crisp KFGQPC Ayah Body (tight spacing, zero wasted vertical voids)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Text(
                      quranCardModel.content.trim(),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontFamily: AppFonts.kfgqpcHafs.name,
                        fontSize: 22,
                        height: 1.9,
                        color: onBg.withValues(alpha: 0.94),
                      ),
                    ),
                  ),

                  // Slim Single-Ayah Audio Progress Bar (only visible when playing)
                  if (hasDuration && progress > 0)
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 3,
                      backgroundColor: border,
                      valueColor: AlwaysStoppedAnimation<Color>(primary),
                    ),

                  // Slim Integrated Footer Bar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: onBg.withValues(alpha: isDark ? 0.03 : 0.02),
                      border: Border(top: BorderSide(color: border.withValues(alpha: 0.65))),
                    ),
                    child: Row(
                      children: [
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            strings.appHomeAyahMeta(surahLabel, formattedAyah, formattedJuz),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: onBg.withValues(alpha: 0.58),
                            ),
                          ),
                        ),
                        CopyButton(content: quranCardModel.content),
                        IconButton(
                          tooltip: strings.shareCardSheetTitle,
                          icon: Icon(Icons.image_outlined, size: 20, color: primary),
                          onPressed: () {
                            ShareCardSheet.show(
                              context,
                              ShareCardPayload(
                                type: ShareCardType.ayah,
                                mainText: quranCardModel.content,
                                sourceLabel: strings.appHomeAyahMeta(
                                  surahLabel,
                                  formattedAyah,
                                  formattedJuz,
                                ),
                                badgeLabel: strings.shareCardTypeAyah,
                                fontFamily: 'kfgqpcHafs',
                                plainTextFallback: quranCardModel.content,
                              ),
                            );
                          },
                        ),
                        ShareButton(content: quranCardModel.content),
                        FavoriteButton(item: quranCardModel),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
