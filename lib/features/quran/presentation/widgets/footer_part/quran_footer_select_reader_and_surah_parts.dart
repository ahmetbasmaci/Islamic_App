import 'package:flutter/material.dart';
import '../../../quran.dart';

class QuranFooterSelectReaderAndSurahParts extends StatelessWidget {
  const QuranFooterSelectReaderAndSurahParts({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: <Widget>[
        Expanded(flex: 3, child: QuranSelectReaderDropDown()),
        SizedBox(width: 8),
        Expanded(flex: 2, child: QuranSelectSurahDropDown()),
      ],
    );
  }
}
