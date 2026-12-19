import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/features/shell/presentation/pages/main_shell_page.dart';
import 'package:zad_almumin/src/injection_container.dart';
import '../../../quran.dart';

class QuranEndDrawer extends StatelessWidget {
  const QuranEndDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final primary = context.themeColors.primary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    return BlocProvider(
      create: (context) => GetItManager.instance.quranEndDrawerCubit,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Drawer(
          width: context.width * 0.8,
          backgroundColor: context.themeColors.background,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.horizontal(left: Radius.circular(22)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.only(bottom: MainShellPage.navBarHeight + bottomInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(12, 14, 16, 12),
                    decoration: BoxDecoration(
                      color: surface,
                      border: Border(bottom: BorderSide(color: border)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(Icons.bookmarks_rounded, color: primary, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'الإشارات المرجعية',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: context.themeColors.onBackground,
                                ),
                              ),
                              Text(
                                'الصفحات والآيات المحفوظة',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: context.themeColors.onBackground.withValues(alpha: 0.58),
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'إغلاق',
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 10, 12, 8),
                    child: QuranEndDrawerPagesTitles(),
                  ),
                  const QuranEndDrawerPages(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
