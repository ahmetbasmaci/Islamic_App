import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/features/quran/presentation/widgets/search/quran_search_tafseer_fts_result.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/src/injection_container.dart';

enum _QuranSearchScope { quran, tafseer }

class QuranSearchSuggestions extends StatefulWidget {
  final String query;
  const QuranSearchSuggestions({super.key, required this.query});

  @override
  State<QuranSearchSuggestions> createState() => _QuranSearchSuggestionsState();
}

class _QuranSearchSuggestionsState extends State<QuranSearchSuggestions> {
  _QuranSearchScope _scope = _QuranSearchScope.quran;

  @override
  Widget build(BuildContext context) {
    final trimmed = widget.query.trim();
    final primary = context.themeColors.primary;
    final isDark = context.isDark;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    return BlocProvider(
      create: (context) => GetItManager.instance.quranSearchCubit,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: border),
                  ),
                  child: Row(
                    children: [
                      _scopeTab(
                        context: context,
                        scope: _QuranSearchScope.quran,
                        icon: Icons.menu_book_rounded,
                        label: 'بحث في القرآن',
                        primary: primary,
                        isDark: isDark,
                      ),
                      const SizedBox(width: 4),
                      _scopeTab(
                        context: context,
                        scope: _QuranSearchScope.tafseer,
                        icon: Icons.bolt_rounded,
                        label: 'بحث في التفسير',
                        primary: primary,
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: trimmed.isEmpty
                    ? _emptyPrompt(context, primary)
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 32),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          child: _scope == _QuranSearchScope.quran
                              ? KeyedSubtree(
                                  key: const ValueKey('search_quran'),
                                  child: QuranSearchSuggestionResultOrder(query: trimmed),
                                )
                              : KeyedSubtree(
                                  key: const ValueKey('search_tafseer'),
                                  child: QuranSearchTafseerFtsResult(query: trimmed),
                                ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _scopeTab({
    required BuildContext context,
    required _QuranSearchScope scope,
    required IconData icon,
    required String label,
    required Color primary,
    required bool isDark,
  }) {
    final selected = _scope == scope;
    final onBg = context.themeColors.onBackground;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_scope != scope) {
            HapticFeedback.selectionClick();
            setState(() => _scope = scope);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
          decoration: BoxDecoration(
            color: selected
                ? primary
                : (isDark ? Colors.transparent : Colors.transparent),
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? Colors.white : onBg.withValues(alpha: 0.65),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : onBg.withValues(alpha: 0.78),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyPrompt(BuildContext context, Color primary) {
    final muted = context.themeColors.onBackground.withValues(alpha: 0.62);
    final isQuran = _scope == _QuranSearchScope.quran;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isQuran ? Icons.menu_book_rounded : Icons.bolt_rounded,
                size: 30,
                color: primary,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isQuran ? 'البحث السريع في القرآن الكريم' : 'البحث الفوري في التفسير الميسّر',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: context.themeColors.onBackground,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isQuran
                  ? 'اكتب كلمة من آية، أو اسم سورة، أو رقم صفحة لتظهر جميع النتائج تلقائياً.'
                  : 'اكتب أي موضوع أو معنى أو كلمة للبحث الفوري في التفسير الميسّر أوفلاين.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, height: 1.55, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}
