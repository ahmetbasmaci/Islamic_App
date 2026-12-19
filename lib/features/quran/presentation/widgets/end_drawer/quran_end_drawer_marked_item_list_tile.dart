import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';

class QuranEndDrawerMarkedItemListTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String pageBadge;
  final bool isAyah;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  const QuranEndDrawerMarkedItemListTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.pageBadge,
    required this.isAyah,
    required this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final primary = context.themeColors.primary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 11, 12, 11),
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
                        pageBadge,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isAyah ? primary : onBg.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                    if (onRemove != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                        tooltip: AppStrings.of(context).quranRemove,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: onBg.withValues(alpha: 0.45),
                        ),
                        onPressed: onRemove,
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: isAyah ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  style: isAyah
                      ? TextStyle(
                          fontFamily: AppFonts.kfgqpcHafs.name,
                          fontSize: 18,
                          height: 1.55,
                          color: onBg,
                        )
                      : TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: onBg,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
