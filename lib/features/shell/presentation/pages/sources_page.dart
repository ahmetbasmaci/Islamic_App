import 'package:flutter/material.dart';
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
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final third = context.themeColors.third;

    final sections = [
      _SourceEntry(
        title: 'مصادر القرآن الكريم والخطوط العثمانية',
        icon: Icons.menu_book_rounded,
        accent: primary,
        points: const [
          'نص المصحف وخطوط الرسم العثماني (hafsData_v18 و hafs.18.ttf): تم جلبها من إصدارات مجمع الملك فهد لطباعة المصحف الشريف عبر المستودع المفتوح (KFGQPC / thetruetruth/quran-data-kfgqpc).',
          'توزيع كلمات المصحف على ١٥ سطراً (٦٠٤ صفحات — مصحف المدينة النبوية): تم جلبه عبر واجهة Quran.com API v4.',
        ],
      ),
      const _SourceEntry(
        title: 'مصادر الروايات واختلاف القراءات',
        icon: Icons.compare_arrows_rounded,
        accent: Color(0xFF9E2A2B),
        points: [
          'نص وخط رواية شعبة عن عاصم (ShoubaData08 و shouba.8.ttf): تم جلبها من إصدارات مجمع الملك فهد لطباعة المصحف الشريف عبر المستودع المفتوح (KFGQPC / thetruetruth/quran-data-kfgqpc).',
          'تمت مطابقة النصّين كلمةً بكلمة لاستخراج ٦٨٣ موضع فرق في ٥٨٤ آية وفق طريق الشاطبية، مع إعداد أصول الرواية وشرح النطق المختصر لكل كلمة.',
        ],
      ),
      _SourceEntry(
        title: 'مصادر التفسير والتفاسير العربية المتاحة',
        icon: Icons.my_library_books_outlined,
        accent: secondary,
        points: const [
          'مصدر التفسير الافتراضي المدمج أوفلاين: واجهة AlQuran.cloud المفتوحة (تفسير الجلالين — الأصغر حجماً لسرعة التطبيق والبحث الفوري أوفلاين).',
          'مصدر التفاسير الإضافية القابلة للتحميل: مكتبة التفاسير العربية المستضافة على Firebase Storage للتطبيق.',
        ],
        arabicTafseers: const [
          _ArabicTafseerInfo(
            name: 'تفسير الجلالين',
            author: 'جلال الدين المحلي والسيوطي',
            isDefault: true,
          ),
          _ArabicTafseerInfo(
            name: 'تفسير ابن كثير (تفسير القرآن العظيم)',
            author: 'عماد الدين إسماعيل بن كثير',
          ),
          _ArabicTafseerInfo(
            name: 'تفسير البغوي (معالم التنزيل)',
            author: 'الحسين بن مسعود البغوي',
          ),
          _ArabicTafseerInfo(
            name: 'التفسير الوسيط للقرآن الكريم',
            author: 'د. محمد سيد طنطاوي',
          ),
          _ArabicTafseerInfo(
            name: 'تفسير القرطبي (الجامع لأحكام القرآن)',
            author: 'أبو عبد الله القرطبي',
          ),
          _ArabicTafseerInfo(
            name: 'تفسير الطبري (جامع البيان)',
            author: 'الإمام أبو جعفر الطبري',
          ),
        ],
        actionLabel: 'فتح مكتبة التفاسير للتحميل والاختيار',
        onActionTap: () => NavigatorHelper.pushNamed(AppRoutes.tafseer),
      ),
      _SourceEntry(
        title: 'مصادر القراء والتلاوات الصوتية',
        icon: Icons.record_voice_over_rounded,
        accent: primary,
        points: const [
          'قراء رواية حفص عن عاصم (آية بآية): تم ربطها بمشروع EveryAyah.com (العفاسي، الحصري، المنشاوي، عبد الباسط، المعيقلي، السديس، الدوسري وغيرهم).',
          'قراء رواية شعبة عن عاصم (سور كاملة): تم ربطها بمكتبة MP3Quran.net (الشيخ علي الحذيفي، الشيخ صابر عبد الحكم، الشيخ أحمد ديبان).',
        ],
      ),
      _SourceEntry(
        title: 'الأحاديث والأذكار ومواقيت الصلاة',
        icon: Icons.verified_outlined,
        accent: third,
        points: const [
          'الأحاديث النبوية من صحيح البخاري، والأذكار اليومية من كتاب «حصن المسلم» للشيخ سعيد بن وهف القحطاني.',
          'مواقيت الصلاة والقبلة: حساب فلكي أوفلاين عبر مكتبة Adhan، مع مزامنة اختيارية عبر AlAdhan API حسب طريقة الحساب والمذهب.',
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
                            'نحرص في تطبيق زاد المؤمن على الشفافية والاعتماد على مصادر قرآنية وعلمية موثوقة ومفتوحة؛ فيما يلي بيان مختصر لمصادر البيانات المستخدمة في التطبيق.',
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
                    'التفاسير العربية المتاحة في التطبيق:',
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
                                          'افتراضي • مدمج أوفلاين',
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
