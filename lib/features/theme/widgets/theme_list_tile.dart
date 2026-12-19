import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import '../../../config/local/l10n.dart';
import '../../../config/theme/app_themes.dart';
import '../cubit/theme_cubit.dart';
import '../../../core/utils/resources/app_icons.dart';

class ThemeListTile extends StatelessWidget {
  const ThemeListTile({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, state) {
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          title: Text(AppStrings.of(context).theme),
          subtitle: Text(AppStrings.of(context).changeTheme),
          leading: AppIcons.animatedLightDark(context),
          trailing: SizedBox(
            width: 122,
            child: AppModernDropdown<Brightness>(
              value: state.theme.brightness,
              compact: true,
              minMenuWidth: 165,
              menuTitle: AppStrings.of(context).theme,
              onChanged: (newValue) => context.read<ThemeCubit>().updateTheme(newValue),
              items: AppThemes.themes.map((ThemeData value) {
                final isDark = value.brightness == Brightness.dark;
                return AppModernDropdownItem<Brightness>(
                  value: value.brightness,
                  label: isDark ? AppStrings.of(context).dark : AppStrings.of(context).light,
                  leading: Icon(
                    isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    size: 17,
                  ),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
}
