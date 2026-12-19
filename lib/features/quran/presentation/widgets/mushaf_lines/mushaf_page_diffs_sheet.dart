import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../domain/entities/mushaf_page_layout.dart';
import '../../../domain/entities/qiraah_riwayah.dart';
import '../../cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import '../../cubit/quran/quran_cubit.dart';

class MushafPageDiffsSheet extends StatefulWidget {
  final int currentPage;

  const MushafPageDiffsSheet({super.key, required this.currentPage});

  static Future<void> show(BuildContext context, int currentPage) {
    final qiraatCubit = context.read<MushafQiraatCubit>();
    final quranCubit = context.read<QuranCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: qiraatCubit),
          BlocProvider.value(value: quranCubit),
        ],
        child: MushafPageDiffsSheet(currentPage: currentPage),
      ),
    );
  }

  @override
  State<MushafPageDiffsSheet> createState() => _MushafPageDiffsSheetState();
}

class _MushafPageDiffsSheetState extends State<MushafPageDiffsSheet> {
  bool _showAllQuran = false;
  late Future<List<AyahDiffSummary>> _diffsFuture;

  @override
  void initState() {
    super.initState();
    _loadDiffs();
  }

  void _loadDiffs() {
    final cubit = context.read<MushafQiraatCubit>();
    _diffsFuture = _showAllQuran
        ? cubit.getAllDiffs()
        : cubit.getPageDiffs(widget.currentPage);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final sheetBg = isDark ? const Color(0xFF1F2428) : const Color(0xFFFFFCF5);
    final primary = context.themeColors.primary;
    final activeRiwayah = context.watch<MushafQiraatCubit>().state.activeRiwayah;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        height: context.height * 0.78,
        decoration: BoxDecoration(
          color: sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.4),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Row(
                children: [
                  Icon(Icons.compare_arrows_rounded, color: primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      activeRiwayah == QiraahRiwayah.hafsAsim
                          ? 'فروقات رواية شعبة عن حفص'
                          : 'فروقات رواية حفص عن شعبة',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: Text('هذه الصفحة (${widget.currentPage.arabicNumber})'),
                      selected: !_showAllQuran,
                      onSelected: (_) {
                        setState(() {
                          _showAllQuran = false;
                          _loadDiffs();
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ChoiceChip(
                      label: const Text('كل المصحف (٥٨٤ آية)'),
                      selected: _showAllQuran,
                      onSelected: (_) {
                        setState(() {
                          _showAllQuran = true;
                          _loadDiffs();
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<List<AyahDiffSummary>>(
                future: _diffsFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final diffs = snapshot.data ?? const [];
                  if (diffs.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'لا توجد فروقات بين حفص وشعبة في هذه الصفحة.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15),
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: diffs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = diffs[index];
                      return _diffSummaryCard(context, item, activeRiwayah);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _diffSummaryCard(
    BuildContext context,
    AyahDiffSummary item,
    QiraahRiwayah activeRiwayah,
  ) {
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final diffAccent = isDark ? const Color(0xFFE57373) : const Color(0xFFB71C1C);

    final firstLabel = activeRiwayah == QiraahRiwayah.hafsAsim ? 'حفص عن عاصم' : 'شعبة عن عاصم';
    final secondLabel = activeRiwayah == QiraahRiwayah.hafsAsim ? 'شعبة عن عاصم' : 'حفص عن عاصم';
    final firstText = activeRiwayah == QiraahRiwayah.hafsAsim ? item.hafsAyah : item.shubahAyah;
    final secondText = activeRiwayah == QiraahRiwayah.hafsAsim ? item.shubahAyah : item.hafsAyah;
    final firstFont = activeRiwayah == QiraahRiwayah.hafsAsim
        ? RiwayahCatalog.hafsFontFamily
        : RiwayahCatalog.shubahFontFamily;
    final secondFont = activeRiwayah == QiraahRiwayah.hafsAsim
        ? RiwayahCatalog.shubahFontFamily
        : RiwayahCatalog.hafsFontFamily;

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        if (item.page != widget.currentPage) {
          context.read<QuranCubit>().goToPage(item.page - 1);
        }
        Navigator.of(context).pop();
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF272C31) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: primary.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  'سورة ${item.surahNameAr} • آية ${item.ayahNumber.arabicNumber}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primary,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                Text(
                  'ص ${item.page.arabicNumber} • ${item.diffCount.arabicNumber} فرق',
                  style: TextStyle(fontSize: 12, color: diffAccent),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              firstLabel,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: primary),
            ),
            Text(
              firstText,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontFamily: firstFont, fontSize: 19, height: 1.6),
            ),
            const Divider(height: 14),
            Text(
              secondLabel,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: diffAccent),
            ),
            Text(
              secondText,
              textDirection: TextDirection.rtl,
              style: TextStyle(fontFamily: secondFont, fontSize: 19, height: 1.6),
            ),
          ],
        ),
      ),
    );
  }
}
