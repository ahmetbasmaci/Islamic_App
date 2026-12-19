import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../utils/app_router.dart';
import '../utils/resources/app_constants.dart';

class NavigatorHelper {
  NavigatorHelper._();

  static Future<void> pushNamed(
    AppRoutes route, {
    Map<String, String>? arguments,
    Object? extra,
  }) async {
    await AppConstants.context.pushNamed(
      route.name,
      pathParameters: arguments ?? {},
      extra: extra,
    );
  }

  static Future<void> pushReplacementNamed(
    AppRoutes route, {
    Map<String, String>? arguments,
    Object? extra,
  }) async {
    AppConstants.context.goNamed(
      route.name,
      pathParameters: arguments ?? {},
      extra: extra,
    );
  }

  /// Safely pops the current route or dialog.
  /// If the navigation stack has no previous route, returns cleanly to the Mushaf root tab.
  static void pop([BuildContext? context]) {
    final targetContext = context ?? AppConstants.navigatorKey.currentContext;
    if (targetContext == null || !targetContext.mounted) return;

    final router = GoRouter.maybeOf(targetContext);
    if (router != null && router.canPop()) {
      router.pop();
      return;
    }

    final navigator = Navigator.maybeOf(targetContext);
    if (navigator != null && navigator.canPop()) {
      navigator.pop();
      return;
    }

    router?.goNamed(AppRoutes.quran.name);
  }
}
