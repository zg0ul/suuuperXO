import Flutter
import StoreKit
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerAppIconChannel(engineBridge.applicationRegistrar.messenger())
    registerPurchasesChannel(engineBridge.applicationRegistrar.messenger())
  }

  /// Product ids the player owns now, from the purchase record Apple signs. Works without RevenueCat. StoreKit checks each
  /// signature; an entry that fails is skipped, and refunded purchases are not in the list.
  static func ownedProducts() async -> [String] {
    var owned: [String] = []
    for await entitlement in StoreKit.Transaction.currentEntitlements {
      if case .verified(let transaction) = entitlement { owned.append(transaction.productID) }
    }
    return owned
  }

  private func registerPurchasesChannel(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "suuuperxo/purchases", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "ownedProducts" else { return result(FlutterMethodNotImplemented) }
      Task { @MainActor in result(await Self.ownedProducts()) }
    }
  }

  /// Dart name to alternate icon set in Assets.xcassets. `zoom` is the primary icon, which has no name.
  private static let alternateIcons = ["pop": "AppIconPop", "board": "AppIconBoard"]

  private func registerAppIconChannel(_ messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "suuuperxo/app_icon", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      let application = UIApplication.shared
      switch call.method {
      case "current":
        guard application.supportsAlternateIcons else { return result(nil) }
        let name = application.alternateIconName
        result(Self.alternateIcons.first { $0.value == name }?.key ?? "zoom")
      case "change":
        let icon = call.arguments as? String ?? ""
        let name = Self.alternateIcons[icon]
        guard name != nil || icon == "zoom" else {
          return result(FlutterError(code: "unknown_icon", message: icon, details: nil))
        }
        application.setAlternateIconName(name) { error in
          DispatchQueue.main.async {
            result(error.map { FlutterError(code: "refused", message: $0.localizedDescription, details: nil) })
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
