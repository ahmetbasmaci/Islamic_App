import 'package:flutter/material.dart';
import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/navigator_helper.dart';
import '../../../../core/utils/app_router.dart';
import '../../../../core/widget/animations/app_motion.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../../locale/widgets/locale_list_tile.dart';
import '../../../theme/widgets/theme_list_tile.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final strings = AppStrings.of(context);

    return AppScaffold(
      title: strings.settings,
      usePadding: false,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        children: [
          AppFadeSlideIn(
            index: 0,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: 6, bottom: 8),
              child: Text(
                strings.appSettingsAppearanceSection,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: context.themeColors.primary,
                ),
              ),
            ),
          ),
          AppFadeSlideIn(
            index: 1,
            child: Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  const ThemeListTile(),
                  Divider(height: 1, indent: 16, endIndent: 16, color: border),
                  const LocaleListTile(),
                  Divider(height: 1, indent: 16, endIndent: 16, color: border),
                  ListTile(
                    leading: Icon(
                      Icons.explore_outlined,
                      color: context.themeColors.primary,
                    ),
                    title: Text(strings.settingsReplayOnboardingTitle),
                    subtitle: Text(strings.settingsReplayOnboardingSubtitle),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
                    onTap: () => NavigatorHelper.pushNamed(AppRoutes.onboarding),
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
