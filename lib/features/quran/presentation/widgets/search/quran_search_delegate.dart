import 'package:flutter/material.dart';
import 'package:zad_almumin/features/quran/quran.dart';

class QuranSearchDelegate extends SearchDelegate {
  final QuranSearchCubit quranSearchCubit;
  QuranSearchDelegate({required this.quranSearchCubit});

  @override
  String get searchFieldLabel => 'ابحث في القرآن والتفسير الميسّر والسور...';

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => close(context, null),
      );

  @override
  List<Widget>? buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(
            tooltip: 'مسح البحث',
            icon: const Icon(Icons.close_rounded),
            onPressed: () => query = '',
          ),
      ];

  @override
  Widget buildResults(BuildContext context) => QuranSearchSuggestions(query: query);

  @override
  Widget buildSuggestions(BuildContext context) => QuranSearchSuggestions(query: query);
}
