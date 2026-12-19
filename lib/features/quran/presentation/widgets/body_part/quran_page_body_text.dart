import 'package:flutter/material.dart';
import '../../../quran.dart';

class QuranPageBodyTexts extends StatelessWidget {
  const QuranPageBodyTexts({super.key, this.page = 0});
  final int page;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Column(
        children: [
          const QuranTextUpPart(),
          QuranTextBodyPart(page: page),
          QuranTextFooterPart(page: page),
        ],
      ),
    );
  }
}
