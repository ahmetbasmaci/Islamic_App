import 'package:flutter/material.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import '../../../domain/entities/qiraah_riwayah.dart';

class MushafSurahHeaderBanner extends StatelessWidget {
  final String surahNameAr;

  const MushafSurahHeaderBanner({
    super.key,
    required this.surahNameAr,
  });

  @override
  Widget build(BuildContext context) {
    final primary = context.themeColors.primary;
    final isDark = context.isDark;
    final bgColor = isDark
        ? primary.withValues(alpha: 0.18)
        : const Color(0xFFF3EAD3);
    final borderColor = isDark
        ? primary.withValues(alpha: 0.55)
        : const Color(0xFFB8964A);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _ornamentDot(borderColor),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'سُورَةُ $surahNameAr',
                textDirection: TextDirection.rtl,
                style: TextStyle(
                  fontFamily: RiwayahCatalog.hafsFontFamily,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : const Color(0xFF1F2B24),
                  height: 1.15,
                ),
              ),
            ),
          ),
          _ornamentDot(borderColor),
        ],
      ),
    );
  }

  Widget _ornamentDot(Color color) {
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}

class MushafBasmalahLine extends StatelessWidget {
  final String fontFamily;
  final double fontSize;

  const MushafBasmalahLine({
    super.key,
    required this.fontFamily,
    this.fontSize = 22.5,
  });

  static const String _basmalahUthmani = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final inkColor = isDark ? const Color(0xFFF4F0E4) : const Color(0xFF080808);

    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          _basmalahUthmani,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: fontSize,
            color: inkColor,
            height: 1.3,
            shadows: [
              Shadow(
                offset: const Offset(0.30, 0.15),
                blurRadius: 0.0,
                color: inkColor.withValues(alpha: isDark ? 0.28 : 0.50),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
