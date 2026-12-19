import 'package:flutter/material.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/core/widget/app_scaffold.dart';

class SourcesPage extends StatelessWidget {
  const SourcesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final third = context.themeColors.third;

    final sections = [
      _SourceEntry(
        title: 'المصحف الشريف والخطوط العثمانية',
        icon: Icons.menu_book_rounded,
        accent: primary,
        points: const [
          'مصحف المدينة النبوية (١٥ سطراً • ٦٠٤ صفحات) بنظام السطور الموحّد.',
          'خطوط الرسم العثماني الصادرة عن مجمع الملك فهد لطباعة المصحف الشريف لروايتي حفص وشعبة عن عاصم.',
        ],
      ),
      const _SourceEntry(
        title: 'الروايات واختلاف القراءات',
        icon: Icons.compare_arrows_rounded,
        accent: Color(0xFF9E2A2B),
        points: [
          'مقارنة رواية حفص عن عاصم وشعبة عن عاصم من طريق الشاطبية.',
          'حصر الفروقات الكلمية (٦٨٣ كلمة في ٥٨٤ آية) مع بيان أصول الرواية وشرح النطق المختصر لكل موضع.',
        ],
      ),
      _SourceEntry(
        title: 'التفاسير المعتمدة',
        icon: Icons.my_library_books_outlined,
        accent: secondary,
        points: const [
          'التفسير الميسّر (إصدار مجمع الملك فهد لطباعة المصحف الشريف) مدمج كاملاً للعمل والبحث الفوري بدون إنترنت.',
          'مكتبة تفاسير إضافية قابلة للتحميل (ابن كثير، السعدي، الطبري، البغوي، الجلالين، القرطبي وغيرها).',
        ],
      ),
      _SourceEntry(
        title: 'القراء والتلاوات الصوتية',
        icon: Icons.record_voice_over_rounded,
        accent: primary,
        points: const [
          'تلاوات رواية حفص عن عاصم (آية بآية): عبر مشروع EveryAyah لنخبة من كبار القراء (العفاسي، الحصري، المنشاوي، عبد الباسط، المعيقلي، الدوسري وغيرهم).',
          'تلاوات رواية شعبة عن عاصم (سور كاملة): عبر مكتبة MP3Quran.net (الشيخ علي الحذيفي، الشيخ صابر عبد الحكم، الشيخ أحمد ديبان).',
        ],
      ),
      _SourceEntry(
        title: 'الأحاديث والأذكار ومواقيت الصلاة',
        icon: Icons.verified_outlined,
        accent: third,
        points: const [
          'الأحاديث النبوية من صحيح البخاري، والأذكار اليومية من كتاب «حصن المسلم» للشيخ سعيد بن وهف القحطاني.',
          'حساب مواقيت الصلاة والقبلة فلكياً أوفلاين عبر معادلات Adhan المعتمدة وواجهة AlAdhan (رابطة العالم الإسلامي، أم القرى، الشؤون الدينية التركية، الهيئة المصرية وغيرها).',
        ],
      ),
    ];

    return AppScaffold(
      title: 'المراجع والمصادر',
      usePadding: false,
      showSettingsBtn: false,
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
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
                            'نحرص في تطبيق زاد المؤمن على الاعتماد على مصادر قرآنية وعلمية موثوقة ومفتوحة؛ فيما يلي ملخص موجز للمراجع المستخدمة في التطبيق.',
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
      ),
    );
  }
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.entry});

  final _SourceEntry entry;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final onBg = context.themeColors.onBackground;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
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
        ],
      ),
    );
  }
}

class _SourceEntry {
  final String title;
  final IconData icon;
  final Color accent;
  final List<String> points;

  const _SourceEntry({
    required this.title,
    required this.icon,
    required this.accent,
    required this.points,
  });
}
