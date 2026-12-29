import 'package:flutter/material.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'theme_colors.dart';

class AppThemes {
  static List<ThemeData> themes = [_light, _dark].toList();

  /// Editorial Parchment & Madinah Emerald (Light Mode)
  /// High-contrast (>= 4.5:1) warm manuscript palette without neon accents.
  static ThemeColors get lightColor => ThemeColors(
        brightness: Brightness.light,
        background: const Color(0xFFFAF6EE), // Warm Mushaf Parchment
        primary: const Color(0xFF14533C), // Deep Madinah Emerald
        secondary: const Color(0xFF9A742E), // Antique Brass Gold
        third: const Color(0xFF2E6B52), // Muted Botanical Sage
        success: const Color(0xFF1E6B47), // Forest Emerald
        error: const Color(0xFF9E2A2B), // Mushaf Rubrication Crimson
        warning: const Color(0xFFB87A14), // Warm Ochre
        onBackground: const Color(0xFF18201C), // Deep Charcoal Ink
        onError: Colors.white,
        onSuccess: Colors.white,
      );

  /// Warm Charcoal-Pine Night Reading (Dark Mode)
  /// Low-glare night palette with verified >= 4.5:1 text & icon contrast.
  static ThemeColors get darkColor => ThemeColors(
        brightness: Brightness.dark,
        background: const Color(0xFF111513), // Deep Warm Charcoal-Pine
        primary: const Color(0xFF52A882), // Soft Sage Emerald
        secondary: const Color(0xFFCFA95E), // Warm Muted Gold
        third: const Color(0xFF72B596), // Soft Mint-Sage
        success: const Color(0xFF4AA976), // Calm Emerald
        error: const Color(0xFFE07A7A), // Soft Coral-Crimson (Qira'at Diff)
        warning: const Color(0xFFDFAB4A), // Warm Amber
        onBackground: const Color(0xFFEDE8DC), // Warm Cream Ink
        onError: const Color(0xFF1A1010),
        onSuccess: const Color(0xFF0E1B14),
      );

  static Color cardSurface(Brightness brightness) =>
      brightness == Brightness.dark ? const Color(0xFF1A201D) : const Color(0xFFFFFDF9);

  static Color hairlineBorder(Brightness brightness) =>
      brightness == Brightness.dark ? const Color(0xFF2C3530) : const Color(0xFFE5DCC8);

  static Color diffAccent(Brightness brightness) =>
      brightness == Brightness.dark ? const Color(0xFFE07A7A) : const Color(0xFF9E2A2B);

  static Color ayahEndAccent(Brightness brightness, Color primary) =>
      brightness == Brightness.dark ? const Color(0xFFD9B86C) : primary;

  static LinearGradient heroGradient(Brightness brightness, Color primary) =>
      LinearGradient(
        begin: AlignmentDirectional.topStart,
        end: AlignmentDirectional.bottomEnd,
        colors: brightness == Brightness.dark
            ? const [Color(0xFF1A2A22), Color(0xFF121A16)]
            : [primary, const Color(0xFF0E3E2C)],
      );

  static final ThemeData _light = _setTheme(lightColor);

  static final ThemeData _dark = _setTheme(darkColor);

  static ThemeData _setTheme(ThemeColors themeColors) {
    final isDark = themeColors.brightness == Brightness.dark;
    final cardColor = cardSurface(themeColors.brightness);
    final borderColor = hairlineBorder(themeColors.brightness);
    final mutedText = isDark ? const Color(0xFFA9B2AC) : const Color(0xFF56605A);
    final fontFamily = AppFonts.naskh.name;

    final colorScheme = isDark
        ? ColorScheme.dark(
            primary: themeColors.primary,
            onPrimary: const Color(0xFF0B1F16),
            secondary: themeColors.secondary,
            onSecondary: const Color(0xFF1F1707),
            surface: themeColors.background,
            onSurface: themeColors.onBackground,
            surfaceContainerHighest: cardColor,
            error: themeColors.error,
            onError: themeColors.onError,
            outline: borderColor,
          )
        : ColorScheme.light(
            primary: themeColors.primary,
            onPrimary: Colors.white,
            secondary: themeColors.secondary,
            onSecondary: Colors.white,
            surface: themeColors.background,
            onSurface: themeColors.onBackground,
            surfaceContainerHighest: cardColor,
            error: themeColors.error,
            onError: themeColors.onError,
            outline: borderColor,
          );

    return ThemeData(
      useMaterial3: true,
      brightness: themeColors.brightness,
      fontFamily: fontFamily,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: themeColors.background,
      canvasColor: themeColors.background,
      dividerColor: borderColor,
      textTheme: _appTextTheme(themeColors, mutedText, fontFamily),
      appBarTheme: AppBarTheme(
        backgroundColor: cardColor,
        foregroundColor: themeColors.onBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        iconTheme: IconThemeData(color: themeColors.primary, size: 22),
        titleTextStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: themeColors.onBackground,
        ),
        shape: Border(bottom: BorderSide(color: borderColor, width: 1)),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: borderColor, width: 1),
        ),
      ),
      iconTheme: _appIconThemeData(themeColors),
      iconButtonTheme: _appIconButtonThemeData(themeColors),
      dialogTheme: _appDialogTheme(cardColor, borderColor),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      listTileTheme: _appListTileThemeData(themeColors),
      dividerTheme: DividerThemeData(
        color: borderColor,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardColor,
        selectedColor: themeColors.primary.withValues(alpha: 0.14),
        side: BorderSide(color: borderColor),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: TextStyle(
          fontFamily: fontFamily,
          fontSize: 13,
          color: themeColors.onBackground,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: themeColors.primary, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: themeColors.primary,
          foregroundColor: colorScheme.onPrimary,
          elevation: 0,
          minimumSize: const Size(48, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      drawerTheme: DrawerThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(20)),
        ),
      ),
    );
  }

  static TextTheme _appTextTheme(
    ThemeColors colors,
    Color mutedText,
    String fontFamily,
  ) {
    return TextTheme(
      headlineSmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: colors.onBackground,
        height: 1.35,
      ),
      titleLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: colors.onBackground,
        height: 1.4,
      ),
      titleMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: colors.onBackground,
        height: 1.4,
      ),
      bodyLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 16,
        color: colors.onBackground,
        height: 1.6,
      ),
      bodyMedium: TextStyle(
        fontFamily: fontFamily,
        fontSize: 15,
        color: colors.onBackground,
        height: 1.55,
      ),
      bodySmall: TextStyle(
        fontFamily: fontFamily,
        fontSize: 13,
        color: mutedText,
        height: 1.45,
      ),
      labelLarge: TextStyle(
        fontFamily: fontFamily,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: colors.onBackground,
      ),
    );
  }

  static IconThemeData _appIconThemeData(ThemeColors themeColors) {
    return IconThemeData(
      color: themeColors.primary,
      size: AppSizes.icon,
    );
  }

  static IconButtonThemeData _appIconButtonThemeData(ThemeColors themeColors) {
    return IconButtonThemeData(
      style: ButtonStyle(
        minimumSize: WidgetStateProperty.all<Size>(const Size(44, 44)),
        iconSize: WidgetStateProperty.all<double>(22),
        foregroundColor: WidgetStateProperty.all<Color>(themeColors.primary),
      ),
    );
  }

  static ListTileThemeData _appListTileThemeData(ThemeColors themeColors) {
    return ListTileThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      selectedColor: themeColors.primary,
      selectedTileColor: themeColors.primary.withValues(alpha: 0.11),
      iconColor: themeColors.primary,
    );
  }

  static DialogThemeData _appDialogTheme(Color cardColor, Color borderColor) {
    return DialogThemeData(
      backgroundColor: cardColor,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: borderColor, width: 1),
      ),
    );
  }
}
