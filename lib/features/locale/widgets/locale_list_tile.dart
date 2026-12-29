import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/services/prayer_bar_helper.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import 'package:zad_almumin/features/pray_times/presentation/cubit/pray_times_cubit.dart';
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
          trailing: SizedBox(
            width: 122,
            child: AppModernDropdown<String>(
              value: current,
              compact: true,
              minMenuWidth: 165,
              menuTitle: AppStrings.of(context).language,
              onChanged: (newValue) {
                context.read<LocaleCubit>().changeLocale(newValue);
                try {
                  final day = context.read<PrayTimesCubit>().state.currentDayPrayDetailesModel;
                  PrayerBarHelper.syncPrayerBar(day, localeCode: newValue);
                } catch (_) {}
              },
              items: supported
                  .map(
                    (code) => AppModernDropdownItem<String>(
                      value: code,
                      label: _displayNameForLocale(code),
                    ),
                  )
                  .toList(),
            ),
          ),
        );
      },
    );
  }
}
