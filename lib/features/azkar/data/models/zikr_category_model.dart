import 'package:flutter/material.dart';
import '../../../../config/local/l10n.dart';
import '../../../../core/utils/enums/enums.dart';

extension ZikrCategoriesLocalization on ZikrCategories {
  String localizedTitle(AppStrings s) {
    switch (this) {
      case ZikrCategories.morning:
        return s.morningZikr;
      case ZikrCategories.evening:
        return s.eveningZikr;
      case ZikrCategories.wakeUp:
        return s.wakeUpZikr;
      case ZikrCategories.sleep:
        return s.sleepZikr;
      case ZikrCategories.travel:
        return s.travelZikr;
      case ZikrCategories.eating:
        return s.eatingZikr;
      case ZikrCategories.mosque:
        return s.mosqueZikr;
      case ZikrCategories.home:
        return s.homeZikr;
      case ZikrCategories.toilet:
        return s.toiletZikr;
      case ZikrCategories.haj:
        return s.hajZikr;
      case ZikrCategories.allahNames:
        return s.allahNamesZikr;
      case ZikrCategories.afterPrayer:
        return s.azkarAfterPrayer;
      case ZikrCategories.mosqueEnter:
        return s.azkarMosqueEnter;
      case ZikrCategories.mosqueExit:
        return s.azkarMosqueExit;
      case ZikrCategories.homeEnter:
        return s.azkarHomeEnter;
      case ZikrCategories.homeExit:
        return s.azkarHomeExit;
      case ZikrCategories.eatingBefore:
        return s.azkarEatingBefore;
      case ZikrCategories.eatingAfter:
        return s.azkarEatingAfter;
      case ZikrCategories.toiletEnter:
        return s.azkarToiletEnter;
      case ZikrCategories.toiletExit:
        return s.azkarToiletExit;
      case ZikrCategories.adhanWudu:
        return s.azkarAdhanWudu;
      case ZikrCategories.distress:
        return s.azkarDistress;
      case ZikrCategories.rainWind:
        return s.azkarRainWind;
      case ZikrCategories.ruqyahSick:
        return s.azkarRuqyahSick;
      case ZikrCategories.dailySunnah:
        return s.azkarDailySunnah;
      case ZikrCategories.comprehensiveDua:
        return s.azkarComprehensiveDua;
    }
  }
}

class ZikrCategoryModel {
  final String title;
  final ZikrCategories category;
  final String imagePath;
  final IconData? icon;

  ZikrCategoryModel({
    required this.title,
    required this.category,
    required this.imagePath,
    this.icon,
  });

  String localizedTitle(BuildContext context) =>
      category.localizedTitle(AppStrings.of(context));
}
