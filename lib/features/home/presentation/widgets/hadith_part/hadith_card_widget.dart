import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/widget/buttons/copy_button.dart';
import 'package:zad_almumin/core/widget/buttons/share_button.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_models.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_sheet.dart';
import 'package:zad_almumin/features/favorite_button/presentation/widgets/favorite_button.dart';
import 'package:zad_almumin/features/home/home.dart';

class HadithCardWidget extends StatelessWidget {
  final HadithCardModel hadithCardModel;
  final bool fromFavoritePage;
  final VoidCallback? onReferesh;

  const HadithCardWidget({
    super.key,
    required this.hadithCardModel,
    required this.onReferesh,
  }) : fromFavoritePage = false;

  const HadithCardWidget.fromFavorite({
    super.key,
    required this.hadithCardModel,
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
    final secondary = context.themeColors.secondary;
    final onBg = context.themeColors.onBackground;

    final sanad = hadithCardModel.hadithSanad.trim();
    final matn = hadithCardModel.hadithText.trim();
    final rawBookName = hadithCardModel.hadithBookName.trim();
    final bookName = rawBookName == 'صحيح البخاري'
        ? strings.appSahihBukhari
        : rawBookName;
    final chapterBook = hadithCardModel.chapterBookname.trim();
    final chapterName = hadithCardModel.chapterName.trim();
    final fullCopy = sanad.isNotEmpty ? '$sanad\n$matn' : matn;
    final formattedId = isAr
        ? hadithCardModel.hadithId.arabicNumber
        : hadithCardModel.hadithId.toString();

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
            // Compact Header Row
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 14, 0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: secondary.withValues(alpha: isDark ? 0.2 : 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.auto_stories_rounded, size: 14, color: secondary),
                        const SizedBox(width: 5),
                        Text(
                          strings.appHomeHadithOfDay,
                          style: TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w800,
                            color: secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (bookName.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        bookName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: onBg.withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  if (!fromFavoritePage && onReferesh != null)
                    IconButton(
                      tooltip: strings.appHomeAnotherHadith,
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

            // Hadith Sanad & Matn Body (tight, readable, zero wasted voids)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (sanad.isNotEmpty) ...[
                    Text(
                      sanad,
                      textAlign: TextAlign.right,
                      textDirection: TextDirection.rtl,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.55,
                        color: onBg.withValues(alpha: 0.62),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                  Text(
                    matn,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontSize: 16.5,
                      height: 1.8,
                      fontWeight: FontWeight.w600,
                      color: onBg.withValues(alpha: 0.94),
                    ),
                  ),
                ],
              ),
            ),

            // Compact Metadata Chips (Book / Chapter / Hadith #)
            if (chapterBook.isNotEmpty || chapterName.isNotEmpty || hadithCardModel.hadithId > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: isDark ? 0.12 : 0.055),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (chapterBook.isNotEmpty) _metaChip(chapterBook, onBg),
                      if (chapterName.isNotEmpty)
                        _metaChip(strings.appHomeHadithChapter(chapterName), onBg),
                      if (hadithCardModel.hadithId > 0)
                        _metaChip(strings.appHomeHadithNumber(formattedId), primary),
                    ],
                  ),
                ),
              ),

            // Slim Footer Row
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
                      bookName.isNotEmpty ? bookName : strings.appHomeHadithFallback,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: onBg.withValues(alpha: 0.56),
                      ),
                    ),
                  ),
                  CopyButton(content: fullCopy),
                  IconButton(
                    tooltip: strings.shareCardSheetTitle,
                    icon: Icon(Icons.image_outlined, size: 20, color: secondary),
                    onPressed: () {
                      ShareCardSheet.show(
                        context,
                        ShareCardPayload(
                          type: ShareCardType.hadith,
                          mainText: matn,
                          secondaryText: sanad.isNotEmpty ? sanad : null,
                          sourceLabel: bookName.isNotEmpty
                              ? (hadithCardModel.hadithId > 0
                                  ? '$bookName • $formattedId'
                                  : bookName)
                              : strings.appHomeHadithFallback,
                          badgeLabel: strings.appHomeHadithOfDay,
                          plainTextFallback: fullCopy,
                        ),
                      );
                    },
                  ),
                  ShareButton(content: fullCopy),
                  FavoriteButton(item: hadithCardModel),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaChip(String text, Color color) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        height: 1.4,
        fontWeight: FontWeight.w600,
        color: color.withValues(alpha: 0.78),
      ),
    );
  }
}
