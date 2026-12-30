import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/features/quran/domain/entities/mutashabih_entry.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/features/quran/presentation/cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import 'package:zad_almumin/features/quran/presentation/cubit/quran/quran_cubit.dart';
import 'package:zad_almumin/features/quran/presentation/widgets/mushaf_lines/qiraat_diff_highlighter.dart';

/// Interactive quiz testing the user's ability to distinguish similar verses
/// (Mutashabihat) across different surahs. Always includes the sister surah
/// as a smart distractor and reveals both verses side-by-side after answering.
class MutashabihatQuizView extends StatefulWidget {
  const MutashabihatQuizView({super.key});

  @override
  State<MutashabihatQuizView> createState() => _MutashabihatQuizViewState();
}

class _MutashabihatQuizViewState extends State<MutashabihatQuizView> {
  final Random _rng = Random();
  List<MutashabihEntry> _pool = const [];
  int _index = 0;
  List<({int number, String name})> _options = const [];
  int? _pickedSurah;
  int _correctCount = 0;
  int _wrongCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPool();
  }

  Future<void> _loadPool() async {
    setState(() => _loading = true);
    final items = await context
        .read<MushafQiraatCubit>()
        .getRandomMutashabihatForQuiz(limit: 25);
    if (!mounted) return;
    _pool = items;
    _index = 0;
    _buildOptions();
    setState(() => _loading = false);
  }

  void _buildOptions() {
    _pickedSurah = null;
    if (_pool.isEmpty) {
      _options = const [];
      return;
    }
    final entry = _pool[_index];
    final allSurahs = context.read<QuranCubit>().allSurahs;
    final used = <int>{entry.surahA, entry.surahB};
    final opts = <({int number, String name})>[
      (number: entry.surahA, name: entry.surahANameAr),
      (number: entry.surahB, name: entry.surahBNameAr),
    ];

    int attempts = 0;
    while (opts.length < 4 && allSurahs.isNotEmpty && attempts < 100) {
      attempts++;
      final cand = allSurahs[_rng.nextInt(allSurahs.length)];
      if (used.add(cand.number)) {
        opts.add((number: cand.number, name: cand.name.removeTashkil));
      }
    }
    opts.shuffle(_rng);
    _options = opts;
  }

  void _selectOption(int surahNumber) {
    if (_pickedSurah != null || _pool.isEmpty) return;
    final isCorrect = surahNumber == _pool[_index].surahA;
    HapticFeedback.selectionClick();
    setState(() {
      _pickedSurah = surahNumber;
      if (isCorrect) {
        _correctCount++;
      } else {
        _wrongCount++;
      }
    });
  }

  void _nextQuestion() {
    if (_pool.isEmpty) return;
    if (_index + 1 >= _pool.length) {
      _loadPool();
      return;
    }
    setState(() {
      _index++;
      _buildOptions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;
    final success = context.themeColors.success;
    final error = context.themeColors.error;

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_pool.isEmpty) {
      return Center(child: Text(s.mutashabihatEmpty));
    }

    final entry = _pool[_index];
    final answered = _pickedSurah != null;
    final isAr = context.isArabicLang;
    String fmt(int n) => isAr ? n.arabicNumber : '$n';

    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text(
                  '${s.quizCorrectLabel}: ${fmt(_correctCount)}',
                  style: TextStyle(fontWeight: FontWeight.w800, color: success),
                ),
                Text(
                  '${s.quizWrongLabel}: ${fmt(_wrongCount)}',
                  style: TextStyle(fontWeight: FontWeight.w800, color: error),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  s.quizMutashabihatPrompt,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: primary,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  entry.ayahAText,
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: RiwayahCatalog.hafsFontFamily,
                    fontSize: 23,
                    height: 1.8,
                    color: context.themeColors.onBackground,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.5,
            children: _options.map((opt) {
              Color bg = surface;
              Color fg = context.themeColors.onBackground;
              Color bd = border;
              if (answered) {
                if (opt.number == entry.surahA) {
                  bg = success.withValues(alpha: isDark ? 0.25 : 0.14);
                  fg = success;
                  bd = success;
                } else if (opt.number == _pickedSurah) {
                  bg = error.withValues(alpha: isDark ? 0.25 : 0.14);
                  fg = error;
                  bd = error;
                }
              }
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _selectOption(opt.number),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: bd, width: 1.4),
                  ),
                  child: Text(
                    opt.name,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: fg,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          if (answered) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: isDark ? 0.14 : 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: primary.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.quizMutashabihatCompareHint(
                      entry.surahBNameAr,
                      fmt(entry.ayahB),
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  QiraatDiffHighlightedText(
                    text: entry.ayahAText,
                    counterpartText: entry.ayahBText,
                    fontFamily: RiwayahCatalog.hafsFontFamily,
                    fontSize: 18.5,
                  ),
                  const Divider(height: 16),
                  QiraatDiffHighlightedText(
                    text: entry.ayahBText,
                    counterpartText: entry.ayahAText,
                    fontFamily: RiwayahCatalog.hafsFontFamily,
                    fontSize: 18.5,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: _nextQuestion,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(
                s.quizNextQuestion,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
