import 'package:flutter/material.dart';

import '../../../quran.dart';

class QuranTextPart extends StatelessWidget {
  final List<Ayah> ayahs;
  const QuranTextPart({super.key, required this.ayahs});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        QuranRichText(
          textSpanChilderen: ayahs
              .map(
                (ayah) => _basmalahOrAyahBody(ayah, context),
              )
              .toList(),
        ),
      ],
    );
  }

  InlineSpan _basmalahOrAyahBody(Ayah ayah, BuildContext context) {
    if (ayah.isBasmalah) {
      return QuranBasmalahWidget(
        context: context,
        ayah: ayah,
      );
    } else {
      return QuranAyahWidget(
        context: context,
        ayah: ayah,
      );
    }
  }
}
