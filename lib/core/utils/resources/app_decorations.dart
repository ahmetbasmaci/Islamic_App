import 'package:flutter/material.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'resources.dart';

class AppDecorations {
  AppDecorations._();

  static Color _surface(BuildContext context) =>
      AppThemes.cardSurface(context.theme.brightness);

  static Color _border(BuildContext context) =>
      AppThemes.hairlineBorder(context.theme.brightness);

  static List<BoxShadow> _subtleShadow(BuildContext context, {double yOffset = 3}) {
    final isDark = context.isDark;
    return [
      BoxShadow(
        color: Colors.black.withValues(alpha: isDark ? 0.28 : 0.06),
        blurRadius: 12,
        offset: Offset(0, yOffset),
      ),
    ];
  }

  static BoxDecoration quranTopCard(BuildContext context) {
    return BoxDecoration(
      color: _surface(context),
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(AppSizes.cardRadius)),
      border: Border(bottom: BorderSide(color: _border(context), width: 1)),
      boxShadow: _subtleShadow(context, yOffset: 4),
    );
  }

  static BoxDecoration quranBottmCard(BuildContext context) {
    return BoxDecoration(
      color: _surface(context),
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.cardRadius)),
      border: Border(top: BorderSide(color: _border(context), width: 1)),
      boxShadow: _subtleShadow(context, yOffset: -4),
    );
  }

  static BoxDecoration suggesstionCard(BuildContext context) {
    return BoxDecoration(
      color: _surface(context),
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.cardRadius)),
      border: Border.all(color: _border(context), width: 1),
      boxShadow: _subtleShadow(context, yOffset: 2),
    );
  }

  static BoxDecoration cardWithPrimery(BuildContext context) {
    return BoxDecoration(
      color: _surface(context),
      borderRadius: BorderRadius.all(Radius.circular(AppSizes.cardRadius)),
      border: Border.all(
        color: context.themeColors.primary.withValues(alpha: 0.28),
        width: 1,
      ),
      boxShadow: _subtleShadow(context, yOffset: 3),
    );
  }

  static BoxDecoration zikrCard(BuildContext context) {
    return BoxDecoration(
      color: _surface(context),
      borderRadius: BorderRadius.all(Radius.circular(AppSizes.cardRadius)),
      border: Border.all(color: _border(context), width: 1),
      boxShadow: _subtleShadow(context, yOffset: 2),
    );
  }

  static BoxDecoration zikrCardAfterTappingEnd(BuildContext context) {
    return BoxDecoration(
      color: context.themeColors.success.withValues(alpha: context.isDark ? 0.14 : 0.07),
      borderRadius: BorderRadius.all(Radius.circular(AppSizes.cardRadius)),
      border: Border.all(
        color: context.themeColors.success.withValues(alpha: 0.55),
        width: 1.2,
      ),
    );
  }

  static BoxDecoration quranQuestionDecoration({
    required Color backgroundColor,
    required Offset distance,
    required double blure,
  }) {
    return BoxDecoration(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(
        color: Colors.grey.withValues(alpha: 0.28),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          offset: Offset(0, distance.dy.abs().clamp(1.0, 4.0)),
          color: Colors.black.withValues(alpha: 0.07),
          blurRadius: blure.clamp(4.0, 12.0),
        ),
      ],
    );
  }
}
