import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/dart_extention.dart';
import 'package:zad_almumin/core/utils/resources/app_constants.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/features/quran/presentation/cubit/quran/quran_cubit.dart';
import 'app_fonts.dart';

class AppStyles {
  static final String fontFamily = AppFonts.naskh.name;

  AppStyles._();

  static TextStyle titleLarge(BuildContext context) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: 21,
      fontWeight: FontWeight.w700,
      height: 1.35,
      color: context.themeColors.onBackground,
    );
  }

  static TextStyle titleMedium(BuildContext context) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: 18,
      fontWeight: FontWeight.w600,
      height: 1.4,
      color: context.themeColors.onBackground,
    );
  }

  static TextStyle bodyMedium(BuildContext context) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      height: 1.55,
      color: context.themeColors.onBackground,
    );
  }

  static TextStyle bodyMediumBold(BuildContext context) {
    return bodyMedium(context).copyWith(fontWeight: FontWeight.w700);
  }

  static TextStyle quran(BuildContext context) {
    return bodyMedium(context).copyWith(
      fontFamily: RiwayahCatalog.hafsFontFamily,
      height: 1.75,
      fontSize: AppConstants.context.read<QuranCubit>().state.quranFontSize,
    );
  }
}
