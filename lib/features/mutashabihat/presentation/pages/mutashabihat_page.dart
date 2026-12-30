import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';
import 'package:zad_almumin/features/quran/domain/entities/mutashabih_entry.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/features/quran/presentation/cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import 'package:zad_almumin/features/quran/presentation/cubit/quran/quran_cubit.dart';
import 'package:zad_almumin/features/quran/presentation/widgets/mushaf_lines/qiraat_diff_highlighter.dart';

class MutashabihatPage extends StatefulWidget {
  const MutashabihatPage({super.key});

  @override
  State<MutashabihatPage> createState() => _MutashabihatPageState();
}

class _MutashabihatPageState extends State<MutashabihatPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<MutashabihEntry> _entries = const [];
  bool _loading = true;
  int? _selectedSurah;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await context.read<MushafQiraatCubit>().getMutashabihatList(
          surahNumber: _selectedSurah,
          query: _searchCtrl.text.trim(),
          limit: 100,
        );
    if (mounted) {
      setState(() {
        _entries = list;
        _loading = false;
      });
    }
  }

  Color _categoryColor(MutashabihCategory cat, bool isDark) {
    switch (cat) {
      case MutashabihCategory.exact:
        return isDark ? const Color(0xFF66BB9A) : const Color(0xFF0E7A53);
      case MutashabihCategory.opening:
        return isDark ? const Color(0xFF64B5F6) : const Color(0xFF1565C0);
      case MutashabihCategory.ending:
        return isDark ? const Color(0xFFFFB74D) : const Color(0xFFB35C00);
      case MutashabihCategory.similar:
        return isDark ? const Color(0xFFE08B8B) : const Color(0xFF9E2A2B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final surahs = context.read<QuranCubit>().allSurahs;

    return AppScaffold(
      title: s.mutashabihatTitle,
      usePadding: false,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onSubmitted: (_) => _load(),
                    decoration: InputDecoration(
                      hintText: s.mutashabihatSearchHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchCtrl.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                _searchCtrl.clear();
                                _load();
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: surface,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: border),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: _load,
                  icon: const Icon(Icons.search_rounded),
                ),
              ],
            ),
          ),
          if (surahs.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                children: [
                  ChoiceChip(
                    selected: _selectedSurah == null,
                    label: Text(s.mutashabihatAllSurahs),
                    onSelected: (_) {
                      setState(() => _selectedSurah = null);
                      _load();
                    },
                  ),
                  const SizedBox(width: 6),
                  ...surahs.map((surah) {
                    final selected = _selectedSurah == surah.number;
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: ChoiceChip(
                        selected: selected,
                        label: Text(surah.name.removeTashkil),
                        onSelected: (_) {
                          setState(
                            () => _selectedSurah = selected ? null : surah.number,
                          );
                          _load();
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _entries.isEmpty
                    ? Center(
                        child: Text(
                          s.mutashabihatEmpty,
                          style: TextStyle(
                            color: context.themeColors.onBackground.withValues(alpha: 0.65),
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: _entries.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, idx) => _buildEntryCard(
                          context: context,
                          entry: _entries[idx],
                          surface: surface,
                          border: border,
                          isDark: isDark,
                          primary: primary,
                          s: s,
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryCard({
    required BuildContext context,
    required MutashabihEntry entry,
    required Color surface,
    required Color border,
    required bool isDark,
    required Color primary,
    required AppStrings s,
  }) {
    final accent = _categoryColor(entry.category, isDark);
    final isAr = context.isArabicLang;
    final aNum = isAr ? entry.ayahA.arabicNumber : '${entry.ayahA}';
    final bNum = isAr ? entry.ayahB.arabicNumber : '${entry.ayahB}';
    final pct = (entry.similarity * 100).round();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.22 : 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  entry.category.localizedLabel(s),
                  style: TextStyle(
                    fontSize: 11.2,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$pct%',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _verseBlock(
            context: context,
            label: s.quranSurahAyahLabel(entry.surahANameAr, aNum),
            text: entry.ayahAText,
            otherText: entry.ayahBText,
            page: entry.pageA,
            primary: primary,
            isDark: isDark,
            s: s,
          ),
          const SizedBox(height: 8),
          _verseBlock(
            context: context,
            label: s.quranSurahAyahLabel(entry.surahBNameAr, bNum),
            text: entry.ayahBText,
            otherText: entry.ayahAText,
            page: entry.pageB,
            primary: accent,
            isDark: isDark,
            s: s,
          ),
        ],
      ),
    );
  }

  Widget _verseBlock({
    required BuildContext context,
    required String label,
    required String text,
    required String otherText,
    required int page,
    required Color primary,
    required bool isDark,
    required AppStrings s,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF8F4EB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
              ),
              InkWell(
                onTap: () {
                  context.read<QuranCubit>().goToPage(page - 1);
                  NavigatorHelper.pushReplacementNamed(AppRoutes.quran);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text(
                    s.mutashabihatOpenMushaf,
                    style: TextStyle(
                      fontSize: 11.2,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          QiraatDiffHighlightedText(
            text: text,
            counterpartText: otherText,
            fontFamily: RiwayahCatalog.hafsFontFamily,
            fontSize: 19,
            height: 1.65,
          ),
        ],
      ),
    );
  }
}
