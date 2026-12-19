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
      margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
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

  const MushafBasmalahLine({
    super.key,
    required this.fontFamily,
  });

  static const String _basmalahUthmani = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

  @override
  Widget build(BuildContext context) {
    return Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          _basmalahUthmani,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: 22,
            color: context.isDark ? const Color(0xFFE8E4D9) : const Color(0xFF1C1C1C),
            height: 1.3,
          ),
        ),
      ),
    );
  }
}
