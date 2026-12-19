import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../extentions/extentions.dart';
import '../../utils/resources/app_images.dart';
import '../../utils/resources/app_styles.dart';
import '../../../config/local/l10n.dart';
import '../../../features/theme/cubit/theme_cubit.dart';
import '../../utils/resources/app_icons.dart';

class AppDrawerHeader extends StatelessWidget {
  const AppDrawerHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final primary = context.themeColors.primary;
    final isDark = context.isDark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: isDark ? 0.14 : 0.08),
        border: Border(
          bottom: BorderSide(color: context.theme.dividerColor, width: 1),
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              AppImages.appLogo,
              width: 44,
              height: 44,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.of(context).programSections,
                  style: AppStyles.titleMedium(context).copyWith(color: primary),
                ),
                const SizedBox(height: 2),
                Text(
                  'حفص وشعبة عن عاصم',
                  style: context.theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          BlocBuilder<ThemeCubit, ThemeState>(
            builder: (context, state) {
              return IconButton(
                tooltip: AppStrings.of(context).changeTheme,
                onPressed: () {
                  final next = isDark ? Brightness.light : Brightness.dark;
                  context.read<ThemeCubit>().updateTheme(next);
                },
                icon: AppIcons.animatedLightDark(context),
              );
            },
          ),
        ],
      ),
    );
  }
}
