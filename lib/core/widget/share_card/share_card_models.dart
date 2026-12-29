import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';

enum ShareCardType {
  ayah,
  hadith,
  zikr,
}

enum ShareCardFormat {
  story9x16,
  square1x1;

  double get aspectRatio => this == ShareCardFormat.story9x16 ? 9 / 16 : 1.0;

  double get logicalWidth => 360.0;
  double get logicalHeight => this == ShareCardFormat.story9x16 ? 640.0 : 360.0;
}

enum ShareCardPalette {
  emeraldGold,
  madinahParchment,
  midnightVelvet,
  royalTeal,
  pureMinimal;

  List<Color> get gradientColors {
    switch (this) {
      case ShareCardPalette.emeraldGold:
        return const [Color(0xFF0B2F23), Color(0xFF144B37), Color(0xFF09241B)];
      case ShareCardPalette.madinahParchment:
        return const [Color(0xFFFAF3E0), Color(0xFFF3E6C6), Color(0xFFEAD9B2)];
      case ShareCardPalette.midnightVelvet:
        return const [Color(0xFF0F1419), Color(0xFF1B242B), Color(0xFF0A0E12)];
      case ShareCardPalette.royalTeal:
        return const [Color(0xFF0D2B34), Color(0xFF174D5C), Color(0xFF0A2128)];
      case ShareCardPalette.pureMinimal:
        return const [Color(0xFFFFFFFF), Color(0xFFF7F8F7), Color(0xFFEFF2F0)];
    }
  }

  Color get textColor {
    switch (this) {
      case ShareCardPalette.madinahParchment:
        return const Color(0xFF1F2620);
      case ShareCardPalette.pureMinimal:
        return const Color(0xFF111816);
      default:
        return const Color(0xFFF8F4E8);
    }
  }

  Color get mutedTextColor {
    switch (this) {
      case ShareCardPalette.madinahParchment:
        return const Color(0xFF5A523F);
      case ShareCardPalette.pureMinimal:
        return const Color(0xFF54625C);
      default:
        return const Color(0xFFD8D0BA);
    }
  }

  Color get accentColor {
    switch (this) {
      case ShareCardPalette.emeraldGold:
      case ShareCardPalette.midnightVelvet:
      case ShareCardPalette.royalTeal:
        return const Color(0xFFD8B767);
      case ShareCardPalette.madinahParchment:
        return const Color(0xFF1C5E44);
      case ShareCardPalette.pureMinimal:
        return const Color(0xFF175943);
    }
  }

  Color get borderColor => accentColor.withValues(alpha: 0.55);

  bool get isLight =>
      this == ShareCardPalette.madinahParchment || this == ShareCardPalette.pureMinimal;

  String localizedName(AppStrings s) {
    switch (this) {
      case ShareCardPalette.emeraldGold:
        return s.shareCardPaletteEmerald;
      case ShareCardPalette.madinahParchment:
        return s.shareCardPaletteParchment;
      case ShareCardPalette.midnightVelvet:
        return s.shareCardPaletteMidnight;
      case ShareCardPalette.royalTeal:
        return s.shareCardPaletteTeal;
      case ShareCardPalette.pureMinimal:
        return s.shareCardPaletteMinimal;
    }
  }
}

class ShareCardPayload {
  final ShareCardType type;
  final String mainText;
  final String sourceLabel;
  final String? secondaryText;
  final String? badgeLabel;
  final String? fontFamily;
  final String plainTextFallback;

  const ShareCardPayload({
    required this.type,
    required this.mainText,
    required this.sourceLabel,
    this.secondaryText,
    this.badgeLabel,
    this.fontFamily,
    required this.plainTextFallback,
  });
}
