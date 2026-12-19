import 'package:flutter/material.dart';
import '../../utils/resources/app_sizes.dart';
import 'app_drawer_body.dart';
import 'app_drawer_header.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      width: AppSizes.drawerWith,
      child: const SafeArea(
        child: Column(
          children: [
            AppDrawerHeader(),
            AppDrawerBody(),
          ],
        ),
      ),
    );
  }
}
