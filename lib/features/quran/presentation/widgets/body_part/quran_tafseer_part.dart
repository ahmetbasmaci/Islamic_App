import 'package:flutter/material.dart';
import 'package:zad_almumin/features/shell/presentation/pages/main_shell_page.dart';
import '../../../quran.dart';

class QuranTafseerPart extends StatelessWidget {
  final List<Ayah> ayahs;
  const QuranTafseerPart({super.key, required this.ayahs});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Scrollbar(
      child: ListView.builder(
        padding: EdgeInsets.only(bottom: MainShellPage.navBarHeight + bottomInset + 24),
        itemCount: ayahs.length,
        scrollDirection: Axis.vertical,
        itemBuilder: (context, index) {
          return _basmalahOrAyahOrTafseer(context, ayahs[index]);
        },
      ),
    );
  }

  Widget _basmalahOrAyahOrTafseer(BuildContext context, Ayah ayah) {
    final List<InlineSpan> childs = ayah.isBasmalah
        ? [QuranBasmalahWidget(context: context, ayah: ayah)]
        : [
            QuranAyahWidget(context: context, ayah: ayah),
            QuranTafseerWidget(context: context, ayah: ayah),
          ];

    return QuranRichText(textSpanChilderen: childs);
  }
}
