import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';

class SourcesPage extends StatelessWidget {
  const SourcesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final third = context.themeColors.third;

    final sections = [
      _SourceEntry(
        title: strings.appSourcesQuranTitle,
        icon: Icons.menu_book_rounded,
        accent: primary,
        points: [
          strings.appSourcesQuranPoint1,
          strings.appSourcesQuranPoint2,
        ],
      ),
      _SourceEntry(
        title: strings.appSourcesQiraatTitle,
        icon: Icons.compare_arrows_rounded,
        accent: const Color(0xFF9E2A2B),
        points: [
          strings.appSourcesQiraatPoint1,
          strings.appSourcesQiraatPoint2,
        ],
      ),
      _SourceEntry(
        title: strings.appSourcesTafseerTitle,
        icon: Icons.my_library_books_outlined,
        accent: secondary,
        points: [
          strings.appSourcesTafseerPoint1,
          strings.appSourcesTafseerPoint2,
        ],
        arabicTafseers: [
          _ArabicTafseerInfo(
            name: strings.appSourcesTafseerJalalaynName,
            author: strings.appSourcesTafseerJalalaynAuthor,
            isDefault: true,
          ),
          _ArabicTafseerInfo(
            name: strings.appSourcesTafseerIbnKathirName,
            author: strings.appSourcesTafseerIbnKathirAuthor,
          ),
          _ArabicTafseerInfo(
            name: strings.appSourcesTafseerBaghawiName,
            author: strings.appSourcesTafseerBaghawiAuthor,
          ),
          _ArabicTafseerInfo(
            name: strings.appSourcesTafseerWaseetName,
            author: strings.appSourcesTafseerWaseetAuthor,
          ),
          _ArabicTafseerInfo(
            name: strings.appSourcesTafseerQurtubiName,
            author: strings.appSourcesTafseerQurtubiAuthor,
          ),
          _ArabicTafseerInfo(
            name: strings.appSourcesTafseerTabariName,
            author: strings.appSourcesTafseerTabariAuthor,
          ),
        ],
        actionLabel: strings.appSourcesOpenTafseerLibrary,
        onActionTap: () => NavigatorHelper.pushNamed(AppRoutes.tafseer),
      ),
      _SourceEntry(
        title: strings.appSourcesRecitersTitle,
        icon: Icons.record_voice_over_rounded,
        accent: primary,
        points: [
          strings.appSourcesRecitersPoint1,
          strings.appSourcesRecitersPoint2,
        ],
      ),
      _SourceEntry(
        title: strings.appSourcesHadithPrayerTitle,
        icon: Icons.verified_outlined,
        accent: third,
        points: [
          strings.appSourcesHadithPrayerPoint1,
          strings.appSourcesHadithPrayerPoint2,
        ],
      ),
    ];

    return AppScaffold(
      title: strings.appSourcesTitle,
      usePadding: false,
      showSettingsBtn: false,
      body: SafeArea(
        top: false,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          itemCount: sections.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) {
              return AppFadeSlideIn(
                index: 0,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: context.isDark ? 0.16 : 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: primary.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, color: primary, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          strings.appSourcesIntro,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.55,
                            color: context.themeColors.onBackground.withValues(alpha: 0.88),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            final item = sections[index - 1];
            return AppFadeSlideIn(
              index: index,
              child: _SourceCard(entry: item),
            );
          },
        ),
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.entry});

  final _SourceEntry entry;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;
    final primary = context.themeColors.primary;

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
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: entry.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(entry.icon, color: entry.accent, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entry.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: onBg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...entry.points.map(
            (point) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: entry.accent.withValues(alpha: 0.75),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      point,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        color: onBg.withValues(alpha: 0.84),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (entry.arabicTafseers != null && entry.arabicTafseers!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: context.isDark ? 0.08 : 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.appSourcesAvailableArabicTafseers,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...entry.arabicTafseers!.map(
                    (t) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            t.isDefault
                                ? Icons.check_circle_rounded
                                : Icons.download_for_offline_outlined,
                            size: 16,
                            color: t.isDefault ? primary : onBg.withValues(alpha: 0.5),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    Text(
                                      t.name,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: onBg,
                                      ),
                                    ),
                                    if (t.isDefault)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 1.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: primary.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          strings.appSourcesDefaultOfflineBadge,
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w700,
                                            color: primary,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                Text(
                                  t.author,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: onBg.withValues(alpha: 0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (entry.actionLabel != null && entry.onActionTap != null) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: entry.onActionTap,
              icon: const Icon(Icons.my_library_books_outlined, size: 17),
              label: Text(entry.actionLabel!),
              style: OutlinedButton.styleFrom(
                foregroundColor: primary,
                side: BorderSide(color: primary.withValues(alpha: 0.4)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ArabicTafseerInfo {
  final String name;
  final String author;
  final bool isDefault;

  const _ArabicTafseerInfo({
    required this.name,
    required this.author,
    this.isDefault = false,
  });
}

class _SourceEntry {
  final String title;
  final IconData icon;
  final Color accent;
  final List<String> points;
  final List<_ArabicTafseerInfo>? arabicTafseers;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  const _SourceEntry({
    required this.title,
    required this.icon,
    required this.accent,
    required this.points,
    this.arabicTafseers,
    this.actionLabel,
    this.onActionTap,
  });
}
