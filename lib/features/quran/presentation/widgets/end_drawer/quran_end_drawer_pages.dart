import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../quran.dart';

class QuranEndDrawerPages extends StatelessWidget {
  const QuranEndDrawerPages({super.key});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: BlocBuilder<QuranCubit, QuranState>(
        buildWhen: (prev, curr) =>
            prev.markedPages != curr.markedPages || prev.markedAyahs != curr.markedAyahs,
        builder: (context, state) {
          final markedPages = state.markedPages;
          final markedAyahs = state.markedAyahs;

          return PageView(
            controller: context.read<QuranEndDrawerCubit>().pageController,
            children: [
              _markedPagesList(context, markedPages),
              _markedAyahsList(context, markedAyahs),
            ],
          );
        },
      ),
    );
  }

  Widget _markedPagesList(BuildContext context, List<MarkedPage> markedPages) {
    if (markedPages.isEmpty) {
      return _emptyState(
        context,
        icon: Icons.bookmark_border_rounded,
        title: 'لا توجد صفحات محفوظة',
        subtitle: 'اضغط على أيقونة الإشارة المرجعية في شريط المصحف لحفظ الصفحة الحالية.',
      );
    }

    return QuranEndDrawerPageBodyItem(
      itemsCount: markedPages.length,
      itemChild: (int index) {
        final item = markedPages[index];
        final cleanSurah = item.surahName.removeTashkil.trim();
        final surahTitle = cleanSurah.isEmpty
            ? 'صفحة ${item.pageNumber.arabicNumber}'
            : (cleanSurah.startsWith('سورة') ? cleanSurah : 'سورة $cleanSurah');

        return QuranEndDrawerMarkedItemListTile(
          title: surahTitle,
          subtitle: 'الجزء ${item.juz.arabicNumber}',
          pageBadge: 'ص ${item.pageNumber.arabicNumber}',
          isAyah: false,
          onTap: () => context.read<QuranCubit>().openBookmarkedPage(item.pageNumber),
          onRemove: () => context.read<QuranCubit>().removeMarkedPage(item.pageNumber),
        );
      },
    );
  }

  Widget _markedAyahsList(BuildContext context, List<Ayah> markedAyahs) {
    if (markedAyahs.isEmpty) {
      return _emptyState(
        context,
        icon: Icons.format_quote_rounded,
        title: 'لا توجد آيات محفوظة',
        subtitle: 'اضغط ضغطة طويلة على أي آية في المصحف ثم اختر إضافة إلى الإشارات المرجعية.',
      );
    }

    return QuranEndDrawerPageBodyItem(
      itemsCount: markedAyahs.length,
      itemChild: (int index) {
        final ayah = markedAyahs[index];
        final cleanSurah = ayah.surahName.removeTashkil.trim();
        final surahTitle = cleanSurah.startsWith('سورة') ? cleanSurah : 'سورة $cleanSurah';

        return QuranEndDrawerMarkedItemListTile(
          title: ayah.text.trim(),
          subtitle: '$surahTitle • آية ${ayah.number.arabicNumber} • ج ${ayah.juz.arabicNumber}',
          pageBadge: 'ص ${ayah.page.arabicNumber}',
          isAyah: true,
          onTap: () => context.read<QuranCubit>().openBookmarkedAyah(ayah),
          onRemove: () => context.read<QuranCubit>().removeMarkedAyah(ayah),
        );
      },
    );
  }

  Widget _emptyState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final primary = context.themeColors.primary;
    final muted = context.themeColors.onBackground.withValues(alpha: 0.6);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: primary),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: context.themeColors.onBackground,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, height: 1.5, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}
