import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';

import '../../../../quran.dart';

class QuranFooterResitationSettingsSelectReader extends StatelessWidget {
  const QuranFooterResitationSettingsSelectReader({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(AppStrings.of(context).quranReciterLabel),
        const SizedBox(width: 12),
        const Expanded(child: QuranSelectReaderDropDown()),
      ],
    );
  }
}
