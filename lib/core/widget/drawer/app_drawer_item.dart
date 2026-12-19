import 'package:flutter/material.dart';
import '../../extentions/extentions.dart';
import '../../helpers/navigator_helper.dart';
import '../../utils/app_router.dart';

class AppDrawerItem extends StatelessWidget {
  const AppDrawerItem({
    super.key,
    required this.context,
    required this.title,
    required this.icon,
    required this.route,
  });

  final BuildContext context;
  final String title;
  final Widget icon;
  final AppRoutes route;

  @override
  Widget build(BuildContext context) {
    final current = context.currentRoute ?? '';
    final bool selected = current.contains(route.name);
    final bool isRootDestination =
        current.contains(AppRoutes.quran.name) || current.contains(AppRoutes.home.name);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: ListTile(
        leading: icon,
        title: Text(
          title,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        selected: selected,
        onTap: () async {
          Navigator.of(context).pop();
          if (selected) return;
          if (route == AppRoutes.quran || route == AppRoutes.home) {
            await NavigatorHelper.pushReplacementNamed(route);
          } else if (isRootDestination) {
            await NavigatorHelper.pushNamed(route);
          } else {
            await NavigatorHelper.pushReplacementNamed(route);
          }
        },
      ),
    );
  }
}
