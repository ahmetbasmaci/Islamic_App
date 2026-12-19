import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubit/locale_cubit.dart';
import '../../../config/local/l10n.dart';
import '../../../core/utils/resources/app_icons.dart';

class LocaleListTile extends StatelessWidget {
  const LocaleListTile({super.key});

  String _displayNameForLocale(String code) {
    switch (code) {
      case 'ar':
        return 'العربية';
      case 'en':
        return 'English';
      case 'tr':
        return 'Türkçe';
      default:
        return code;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LocaleCubit, LocaleState>(
      builder: (context, state) {
        final supported = AppStrings.delegate.supportedLocales
            .map((e) => e.languageCode)
            .toSet()
            .toList();
        final current = supported.contains(state.locale) ? state.locale : supported.first;

        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          title: Text(AppStrings.of(context).language),
          subtitle: Text(AppStrings.of(context).changeLanguage),
          leading: AppIcons.language,
          trailing: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: current,
              borderRadius: BorderRadius.circular(12),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  context.read<LocaleCubit>().changeLocale(newValue);
                }
              },
              items: supported.map<DropdownMenuItem<String>>((code) {
                return DropdownMenuItem<String>(
                  value: code,
                  child: Text(_displayNameForLocale(code)),
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
}
