import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/dart_extention.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';

import '../../../../config/local/l10n.dart';
import '../../../../core/utils/resources/resources.dart';
import '../../tafseer.dart';

class TafseerLocaleListTile extends StatelessWidget {
  const TafseerLocaleListTile({super.key});

  String _displayName(String code) {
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
    return ListTile(
      title: Text(AppStrings.of(context).language),
      subtitle: Text(AppStrings.of(context).changeTafseerLanguage),
      leading: AppIcons.language,
      trailing: BlocBuilder<TafseerCubit, TafseerState>(
        builder: (context, state) {
          final supported = AppStrings.delegate.supportedLocales
              .map((l) => l.languageCode)
              .toSet()
              .toList();
          final current = state.locale.isEmpty ? context.localeCode : state.locale;
          final safeValue = supported.contains(current) ? current : supported.first;
          return SizedBox(
            width: 122,
            child: AppModernDropdown<String>(
              value: safeValue,
              compact: true,
              minMenuWidth: 165,
              menuTitle: AppStrings.of(context).language,
              onChanged: (newValue) async {
                await context.read<TafseerCubit>().changeLocale(newValue);
              },
              items: supported
                  .map(
                    (code) => AppModernDropdownItem<String>(
                      value: code,
                      label: _displayName(code),
                    ),
                  )
                  .toList(),
            ),
          );
        },
      ),
    );
  }
}
