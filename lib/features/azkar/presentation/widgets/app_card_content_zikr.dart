import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/utils/enums/enums.dart';
import '../../../../core/widget/animations/animated_list_item_down_to_up.dart';
import '../../../../core/widget/animations/app_motion.dart';
import '../../../../core/widget/buttons/copy_button.dart';
import '../../../../core/widget/buttons/share_button.dart';
import '../../../favorite_button/presentation/widgets/favorite_button.dart';
import '../../azkar.dart';

class ZikrCardWidget extends StatelessWidget {
  ZikrCardWidget.zikr({
    super.key,
    required this.zikrCardModel,
    required this.zikrCategoty,
  })  : isFromFavorite = false,
        allahNamesCardModel = null;

  ZikrCardWidget.zikrFromFavorite({
    super.key,
    this.zikrCardModel,
    ZikrCategories? category,
  })  : isFromFavorite = true,
        zikrCategoty = category ?? ZikrCategories.morning,
        allahNamesCardModel = null;

  ZikrCardWidget.allahNames({
    super.key,
    required this.allahNamesCardModel,
  })  : isFromFavorite = false,
        zikrCardModel = null,
        zikrCategoty = ZikrCategories.allahNames;

  ZikrCardWidget.allahNamesFromFavorite({
    super.key,
    required this.allahNamesCardModel,
  })  : isFromFavorite = true,
        zikrCardModel = null,
        zikrCategoty = ZikrCategories.allahNames;

  final ZikrCardModel? zikrCardModel;
  final AllahNamesCardModel? allahNamesCardModel;

  final ZikrCategories zikrCategoty;
  final bool isFromFavorite;

  @override
  Widget build(BuildContext context) {
    return zikrCategoty == ZikrCategories.allahNames ? _allahNamesBody(context) : _azkarsBody(context);
  }

  Widget _allahNamesBody(BuildContext context) {
    return _buildSleekCard(
      context: context,
      index: 0,
      title: allahNamesCardModel!.name,
      content: allahNamesCardModel!.content,
      description: '',
      initialCount: -1,
    );
  }

  Widget _azkarsBody(BuildContext context) {
    final model = zikrCardModel!;
    if (model.haveList && model.list.isNotEmpty) {
      return ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: model.list.length,
        itemBuilder: (context, idx) {
          final item = model.list[idx];
          final content = ((item['content'] ?? item['zekr']) ?? '').toString().trim();
          final title = idx == 0 ? model.title : '${model.title} (${(idx + 1).arabicNumber})';
          return _buildSleekCard(
            context: context,
            index: idx,
            title: title,
            content: content,
            description: model.description,
            initialCount: model.count,
          );
        },
      );
    }
    return _buildSleekCard(
      context: context,
      index: 0,
      title: model.title,
      content: model.content,
      description: model.description,
      initialCount: model.count,
    );
  }

  Widget _buildSleekCard({
    required BuildContext context,
    required int index,
    required String title,
    required String content,
    required String description,
    required int initialCount,
  }) {
    final isDark = context.isDark;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final success = context.themeColors.success;
    final onBg = context.themeColors.onBackground;

    int remaining = initialCount;

    return AnimatedListItemDownToUp(
      index: index,
      child: StatefulBuilder(
        builder: (context, setState) {
          final hasCounter = initialCount > 0 && !isFromFavorite;
          final isDone = hasCounter && remaining <= 0;
          final accent = isDone ? success : primary;
          final cleanTitle = title.trim();
          final cleanDesc = description.trim();

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: AppPressableScale(
              borderRadius: BorderRadius.circular(18),
              onTap: hasCounter && remaining > 0
                  ? () {
                      HapticFeedback.lightImpact();
                      setState(() => remaining--);
                    }
                  : null,
              child: Container(
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDone ? success.withValues(alpha: 0.45) : border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (cleanTitle.isNotEmpty || hasCounter)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                        child: Row(
                          children: [
                            if (cleanTitle.isNotEmpty)
                              Expanded(
                                child: Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: primary.withValues(alpha: isDark ? 0.18 : 0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      cleanTitle,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w800,
                                        color: primary,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            else
                              const Spacer(),
                            if (hasCounter)
                              Container(
                                width: 38,
                                height: 38,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: isDark ? 0.2 : 0.12),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: accent.withValues(alpha: 0.5), width: 1.4),
                                ),
                                child: isDone
                                    ? Icon(Icons.check_rounded, color: accent, size: 18)
                                    : Text(
                                        remaining.localizedNumber(context.localeCode),
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                          color: accent,
                                        ),
                                      ),
                              ),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: Text(
                        content.trim(),
                        textAlign: TextAlign.right,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontSize: 16.5,
                          height: 1.75,
                          color: onBg.withValues(alpha: 0.92),
                        ),
                      ),
                    ),
                    if (cleanDesc.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                          decoration: BoxDecoration(
                            color: secondary.withValues(alpha: isDark ? 0.14 : 0.08),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            cleanDesc,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.5,
                              color: onBg.withValues(alpha: 0.72),
                            ),
                          ),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: onBg.withValues(alpha: isDark ? 0.03 : 0.02),
                        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(17)),
                        border: Border(top: BorderSide(color: border.withValues(alpha: 0.6))),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          CopyButton(content: content),
                          ShareButton(content: content),
                          FavoriteButton(item: zikrCardModel ?? allahNamesCardModel!),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
