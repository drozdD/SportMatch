import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Key comes from ios/Flutter/Secrets.xcconfig (gitignored) via Info.plist.
    GMSServices.provideAPIKey(Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String ?? "")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Maps key (Secrets.xcconfig) + bundle id header, needed to use the iOS-restricted key for REST calls (Places).
    let channel = FlutterMethodChannel(name: "pl.sportmatch/keys", binaryMessenger: engineBridge.applicationRegistrar.messenger())
    channel.setMethodCallHandler { _, result in
      result([
        "key": Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String ?? "",
        "headers": ["X-Ios-Bundle-Identifier": Bundle.main.bundleIdentifier ?? ""],
      ])
    }
  }
}
