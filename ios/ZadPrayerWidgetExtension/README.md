# ZadPrayerWidgetExtension (iOS WidgetKit + Lock Screen Template)

This folder contains the ready-to-attach SwiftUI WidgetKit extension that pairs with Flutter's `IosWidgetBridge` (`lib/core/services/ios_widget_bridge.dart`) and `AppDelegate.swift` (`com.ahmet.zad_almumin/ios_widget`).

**Intentionally NOT wired into `ios/Runner.xcodeproj/project.pbxproj` yet** so Windows/Codemagic CI builds for `com.ahmet.zadalmumin` continue signing and uploading cleanly without requiring a new extension provisioning profile.

## 3 Steps to Enable (When Ready on Apple Developer Portal / Mac Xcode)

1. In **Apple Developer Portal**, create App Group `group.com.ahmet.zadalmumin` and enable it on both `com.ahmet.zadalmumin` and a new App ID `com.ahmet.zadalmumin.ZadPrayerWidget`.
2. In **Xcode**, add a new **Widget Extension** target named `ZadPrayerWidgetExtension` (bundle ID `com.ahmet.zadalmumin.ZadPrayerWidget`), add `ZadPrayerWidget.swift` to it, and enable the `group.com.ahmet.zadalmumin` App Group capability on both `Runner` and `ZadPrayerWidgetExtension`.
3. Update `codemagic.yaml` signing config to fetch provisioning profiles for both bundle IDs.
