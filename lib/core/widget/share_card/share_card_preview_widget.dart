import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';

import 'share_card_models.dart';

class ShareCardPreviewWidget extends StatelessWidget {
  final ShareCardPayload payload;
  final ShareCardPalette palette;
  final ShareCardFormat format;
  final bool showSecondaryText;

  const ShareCardPreviewWidget({
    super.key,
    required this.payload,
    required this.palette,
    required this.format,
    this.showSecondaryText = true,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isStory = format == ShareCardFormat.story9x16;
    final hasSecondary =
        showSecondaryText && (payload.secondaryText?.trim().isNotEmpty ?? false);
    final fontSize = _resolveFontSize(
      length: payload.mainText.length,
      isStory: isStory,
      hasSecondary: hasSecondary,
    );

    return Container(
      width: format.logicalWidth,
      height: format.logicalHeight,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.gradientColors,
        ),
      ),
      child: Stack(
        children: [
          // Subtle geometric decorative circles
          Positioned(
            top: -56,
            right: -56,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.accentColor.withValues(alpha: 0.14),
                  width: 1.4,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: -48,
            left: -48,
            child: Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: palette.accentColor.withValues(alpha: 0.12),
                  width: 1.4,
                ),
              ),
            ),
          ),
          // Inner ornate frame
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.borderColor, width: 1.2),
                ),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: isStory ? 28 : 16,
                  ),
                  child: Column(
                    children: [
                      _buildTopPill(s),
                      const Spacer(),
                      Flexible(
                        flex: 0,
                        child: _buildMainQuote(fontSize, isStory, hasSecondary),
                      ),
                      if (hasSecondary) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: 44,
                          height: 1.4,
                          color: palette.accentColor.withValues(alpha: 0.55),
                        ),
                        const SizedBox(height: 10),
                        Flexible(
                          flex: 0,
                          child: Text(
                            payload.secondaryText!.trim(),
                            textAlign: TextAlign.center,
                            textDirection: TextDirection.rtl,
                            maxLines: isStory ? 5 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isStory ? 12.2 : 10.5,
                              height: 1.6,
                              color: palette.mutedTextColor,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      _buildSourceChip(),
                      const Spacer(),
                      _buildFooterBranding(s),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _resolveFontSize({
    required int length,
    required bool isStory,
    required bool hasSecondary,
  }) {
    final base = isStory ? 26.0 : 21.0;
    final penalty = hasSecondary ? 2.5 : 0.0;
    double size;
    if (length <= 55) {
      size = base;
    } else if (length <= 120) {
      size = base - 4.0;
    } else if (length <= 220) {
      size = base - 7.5;
    } else if (length <= 360) {
      size = base - 10.5;
    } else {
      size = base - 12.5;
    }
    return math.max(12.5, size - penalty);
  }

  Widget _buildTopPill(AppStrings s) {
    final label = payload.badgeLabel?.isNotEmpty == true
        ? payload.badgeLabel!
        : _typeLabel(s);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: palette.accentColor.withValues(alpha: palette.isLight ? 0.12 : 0.16),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: palette.accentColor.withValues(alpha: 0.45),
          width: 0.9,
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: palette.accentColor,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  String _typeLabel(AppStrings s) {
    switch (payload.type) {
      case ShareCardType.ayah:
        return s.shareCardTypeAyah;
      case ShareCardType.hadith:
        return s.shareCardTypeHadith;
      case ShareCardType.zikr:
        return s.shareCardTypeZikr;
    }
  }

  Widget _buildMainQuote(double fontSize, bool isStory, bool hasSecondary) {
    final isAyah = payload.type == ShareCardType.ayah;
    final maxLines = isStory ? (hasSecondary ? 10 : 14) : (hasSecondary ? 5 : 8);
    return Text(
      payload.mainText.trim(),
      textAlign: TextAlign.center,
      textDirection: TextDirection.rtl,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontFamily: isAyah ? (payload.fontFamily ?? 'kfgqpcHafs') : null,
        fontSize: fontSize,
        height: isAyah ? 1.95 : 1.75,
        fontWeight: isAyah ? FontWeight.w400 : FontWeight.w600,
        color: palette.textColor,
      ),
    );
  }

  Widget _buildSourceChip() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 1,
          color: palette.accentColor.withValues(alpha: 0.65),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            payload.sourceLabel,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: palette.accentColor,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          width: 16,
          height: 1,
          color: palette.accentColor.withValues(alpha: 0.65),
        ),
      ],
    );
  }

  Widget _buildFooterBranding(AppStrings s) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Image.asset(
            'assets/images/icons/app_logo.png',
            width: 24,
            height: 24,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Icon(
              Icons.menu_book_rounded,
              size: 18,
              color: palette.accentColor,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                s.appName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: palette.textColor.withValues(alpha: 0.92),
                  height: 1.15,
                ),
              ),
              Text(
                s.shareCardFooterTagline,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9,
                  color: palette.mutedTextColor.withValues(alpha: 0.85),
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
