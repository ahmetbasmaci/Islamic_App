import Flutter
import UIKit
import UserNotifications
#if canImport(WidgetKit)
import WidgetKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let powerChannelName = "com.ahmet.zad_almumin/device_power"
  private let iosWidgetChannelName = "com.ahmet.zad_almumin/ios_widget"
  private let appGroupSuite = "group.com.ahmet.zadalmumin"
  private let snapshotKey = "zad_prayer_snapshot_json"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()

    FlutterMethodChannel(name: powerChannelName, binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        if call.method == "getDeviceTimeZone" {
          result(TimeZone.current.identifier)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }

    FlutterMethodChannel(name: iosWidgetChannelName, binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        guard let self = self else {
          result(false)
          return
        }
        if call.method == "syncPrayerSnapshot",
           let args = call.arguments as? [String: Any],
           let snapshotJson = args["snapshotJson"] as? String {
          let defaults = UserDefaults(suiteName: self.appGroupSuite) ?? UserDefaults.standard
          defaults.set(snapshotJson, forKey: self.snapshotKey)
          defaults.synchronize()
          #if canImport(WidgetKit)
          if #available(iOS 14.0, *) {
            WidgetCenter.shared.reloadAllTimelines()
          }
          #endif
          result(true)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
  }
}
