import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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
          trailing: DropdownButtonHideUnderline(
            child: DropdownButton<Brightness>(
              value: state.theme.brightness,
              borderRadius: BorderRadius.circular(12),
              onChanged: (Brightness? newValue) {
                if (newValue != null) {
                  context.read<ThemeCubit>().updateTheme(newValue);
                }
              },
              items: AppThemes.themes.map<DropdownMenuItem<Brightness>>(
                (ThemeData value) {
                  final label = value.brightness == Brightness.dark
                      ? AppStrings.of(context).dark
                      : AppStrings.of(context).light;
                  return DropdownMenuItem<Brightness>(
                    value: value.brightness,
                    child: Text(label),
                  );
                },
              ).toList(),
            ),
          ),
        );
      },
    );
  }
}
