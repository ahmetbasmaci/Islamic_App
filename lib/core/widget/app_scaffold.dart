import 'package:flutter/material.dart';
import 'package:zad_almumin/core/utils/resources/app_sizes.dart';
import 'app_appbar.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.body,
    required this.usePadding,
    this.leading,
    this.actions,
    this.floatingActionButton,
    this.showSettingsBtn = false,
    this.showDrawerBtn = false,
    this.showBackBtn,
    this.isRootTab = false,
    this.centerTitle = true,
    this.resizeToAvoidBottomInset = true,
    this.bottom,
  });

  final String title;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showSettingsBtn;
  final bool showDrawerBtn;
  final bool? showBackBtn;
  final bool isRootTab;
  final bool centerTitle;
  final Widget body;
  final Widget? floatingActionButton;
  final bool resizeToAvoidBottomInset;
  final bool usePadding;
  final PreferredSizeWidget? bottom;

  @override
  Widget build(BuildContext context) {
    final effectiveShowBack = showBackBtn ?? !isRootTab;

    return Scaffold(
      appBar: AppAppBar(
        title: title,
        leading: leading,
        actions: actions,
        showSettingsBtn: showSettingsBtn,
        showDrawerBtn: showDrawerBtn,
        showBackBtn: effectiveShowBack,
        centerTitle: centerTitle,
        bottom: bottom,
      ),
      body: usePadding
          ? Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSizes.screenPadding),
              child: body,
            )
          : body,
      floatingActionButton: floatingActionButton,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    );
  }
}
