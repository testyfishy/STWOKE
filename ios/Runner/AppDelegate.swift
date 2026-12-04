import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let channelName = "com.stwoke.stwoke/quick_launch"
  private static let methodGetInitialTrigger = "getInitialCodeStrokeTrigger"
  private static let methodOnTrigger = "onCodeStrokeTrigger"
  private static let deepLinkScheme = "stwoke"
  private static let deepLinkHost = "new-code-stroke"

  private static var quickLaunchChannel: FlutterMethodChannel?
  private static var pendingColdStartTriggerEpochMs: Int64?
  private static var hasConsumedInitialTrigger = false

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let launchUrl = launchOptions?[.url] as? URL {
      _ = AppDelegate.handleIncomingDeepLink(launchUrl)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if AppDelegate.handleIncomingDeepLink(url) {
      return true
    }
    return super.application(app, open: url, options: options)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: AppDelegate.channelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case AppDelegate.methodGetInitialTrigger:
        AppDelegate.hasConsumedInitialTrigger = true
        let timestamp = AppDelegate.pendingColdStartTriggerEpochMs
        AppDelegate.pendingColdStartTriggerEpochMs = nil
        result(timestamp)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    AppDelegate.quickLaunchChannel = channel
  }

  /// Checks whether [url] is `stwoke://new-code-stroke`, stamps the exact
  /// millisecond epoch timestamp at receipt, and either buffers it for cold
  /// launch (`getInitialCodeStrokeTrigger`) or pushes it immediately on warm
  /// launch (`onCodeStrokeTrigger`).
  @discardableResult
  static func handleIncomingDeepLink(_ url: URL) -> Bool {
    guard
      url.scheme?.lowercased() == deepLinkScheme,
      url.host?.lowercased() == deepLinkHost
    else {
      return false
    }

    let exactTapEpochMs = Int64(Date().timeIntervalSince1970 * 1000.0)
    if hasConsumedInitialTrigger, let channel = quickLaunchChannel {
      DispatchQueue.main.async {
        channel.invokeMethod(methodOnTrigger, arguments: exactTapEpochMs)
      }
    } else {
      pendingColdStartTriggerEpochMs = exactTapEpochMs
    }
    return true
  }
}
