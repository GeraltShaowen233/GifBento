import Flutter
import StoreKit
import UIKit

private final class LifetimeEntitlementChannel: NSObject, FlutterPlugin {
  private static let channelName = "gifbento/purchase_entitlements"

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: channelName, binaryMessenger: registrar.messenger())
    let instance = LifetimeEntitlementChannel()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "ownsLifetimeProduct",
          let arguments = call.arguments as? [String: Any],
          let productId = arguments["productId"] as? String else {
      result(FlutterMethodNotImplemented)
      return
    }

    if #available(iOS 15.0, *) {
      Task {
        var ownsProduct = false
        for await verificationResult in StoreKit.Transaction.currentEntitlements {
          if case .verified(let transaction) = verificationResult,
             transaction.productID == productId,
             transaction.revocationDate == nil {
            ownsProduct = true
            break
          }
        }
        await MainActor.run { result(ownsProduct) }
      }
    } else {
      result(
        FlutterError(
          code: "unsupported_ios_version",
          message: "StoreKit 2 requires iOS 15 or newer.",
          details: nil
        )
      )
    }
  }
}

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
    LifetimeEntitlementChannel.register(
      with: engineBridge.pluginRegistry.registrar(forPlugin: "LifetimeEntitlementChannel")
    )
  }
}
