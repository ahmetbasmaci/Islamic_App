import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import '../helpers/navigator_helper.dart';
import '../utils/app_router.dart';
import '../utils/resources/app_icons.dart';

class AppAppBar extends StatelessWidget implements PreferredSizeWidget {
  const AppAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
    this.showSettingsBtn = false,
    this.showDrawerBtn = false,
    this.showBackBtn,
    this.centerTitle = true,
    this.bottom,
  });

  final String title;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showSettingsBtn;
  final bool showDrawerBtn;
  final bool? showBackBtn;
  final bool centerTitle;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize => Size.fromHeight(
        kToolbarHeight + (bottom?.preferredSize.height ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final leadingWidget = _getLeading(context);
    return AppBar(
      title: Text(title),
      centerTitle: centerTitle,
      automaticallyImplyLeading: false,
      leading: leadingWidget,
      actions: _getActions(context),
      bottom: bottom,
    );
  }

  Widget? _getLeading(BuildContext context) {
    if (leading != null) return leading;
    if (showDrawerBtn) {
      return IconButton(
        tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
        icon: AppIcons.drawer,
        onPressed: () => Scaffold.of(context).openDrawer(),
      );
    }

    final shouldShowBack = showBackBtn ?? true;
    if (shouldShowBack) {
      return IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: const Icon(Icons.arrow_back_rounded),
        onPressed: () => NavigatorHelper.pop(context),
      );
    }
    return null;
  }

  List<Widget>? _getActions(BuildContext context) {
    final List<Widget> actionItems = [];
    if (actions != null) actionItems.addAll(actions!);
    if (showSettingsBtn) {
      actionItems.add(
        IconButton(
          tooltip: AppStrings.of(context).settings,
          icon: AppIcons.settings,
          onPressed: () => NavigatorHelper.pushNamed(AppRoutes.settings),
        ),
      );
    }
    return actionItems.isEmpty ? null : actionItems;
  }
}
