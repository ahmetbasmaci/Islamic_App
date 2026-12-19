import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import '../../../../../core/utils/resources/resources.dart';
import '../../../../theme/theme.dart';
import '../../../quran.dart';

enum _QuranTopMenuAction { toggleTheme, addBookmark }

class QuranTopMenuButton extends StatelessWidget {
  const QuranTopMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, themeState) {
        final isDark = themeState.theme.brightness == Brightness.dark;
        final primary = context.themeColors.primary;
        final strings = AppStrings.of(context);

        return QuranAppbarButton(
          child: AppModernIconMenu<_QuranTopMenuAction>(
            tooltip: 'خيارات الصفحة',
            menuTitle: 'خيارات الصفحة',
            icon: AppIcons.optinosVertical,
            minMenuWidth: 215,
            items: [
              AppModernDropdownItem<_QuranTopMenuAction>(
                value: _QuranTopMenuAction.toggleTheme,
                label: isDark ? 'الوضع النهاري' : 'الوضع الليلي',
                subtitle: isDark ? 'التبديل إلى المظهر الفاتح' : 'التبديل إلى المظهر الداكن',
                leading: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    size: 17,
                    color: primary,
                  ),
                ),
              ),
              AppModernDropdownItem<_QuranTopMenuAction>(
                value: _QuranTopMenuAction.addBookmark,
                label: strings.addBookMark,
                subtitle: 'حفظ الصفحة الحالية في المفضلة',
                leading: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: context.themeColors.secondary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.bookmark_add_outlined,
                    size: 17,
                    color: context.themeColors.secondary,
                  ),
                ),
              ),
            ],
            onSelected: (action) {
              switch (action) {
                case _QuranTopMenuAction.toggleTheme:
                  context.read<ThemeCubit>().triggerTheme();
                  break;
                case _QuranTopMenuAction.addBookmark:
                  context.read<QuranCubit>().showAddQuranPageMarkDialog();
                  break;
              }
            },
          ),
        );
      },
    );
  }
}
