import 'package:flutter/material.dart';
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
    this.centerTitle = true,
  });

  final String title;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showSettingsBtn;
  final bool showDrawerBtn;
  final bool centerTitle;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: Text(title),
      centerTitle: centerTitle,
      leading: _getLeading(context),
      actions: _getActions(context),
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
    return null;
  }

  List<Widget> _getActions(BuildContext context) {
    final List<Widget> actionItems = [];
    if (actions != null) actionItems.addAll(actions!);
    if (showSettingsBtn) {
      actionItems.add(
        IconButton(
          icon: AppIcons.settings,
          onPressed: () => NavigatorHelper.pushNamed(AppRoutes.settings),
        ),
      );
    }
    final modalRoute = ModalRoute.of(context);
    if (modalRoute != null && !modalRoute.isFirst && leading == null && !showDrawerBtn) {
      // Standard back arrow is already rendered automatically by AppBar
    } else if (modalRoute != null && !modalRoute.isFirst) {
      actionItems.add(
        IconButton(
          onPressed: () => NavigatorHelper.pop(),
          icon: AppIcons.backArrow,
        ),
      );
    }
    return actionItems;
  }
}
