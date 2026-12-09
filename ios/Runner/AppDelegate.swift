import Flutter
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
    let channel = FlutterMethodChannel(
      name: "movana/share",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "shareText" {
        guard
          let args = call.arguments as? [String: Any],
          let text = args["text"] as? String
        else {
          result(FlutterError(code: "INVALID_ARGS", message: "Missing text", details: nil))
          return
        }
        DispatchQueue.main.async {
          let vc = UIActivityViewController(activityItems: [text], applicationActivities: nil)
          let rootVC = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow }?
            .rootViewController
          var topVC = rootVC
          while let presented = topVC?.presentedViewController {
            topVC = presented
          }
          if let presenter = topVC {
            if let popover = vc.popoverPresentationController {
              popover.sourceView = presenter.view
              popover.sourceRect = CGRect(
                x: presenter.view.bounds.midX,
                y: presenter.view.bounds.midY,
                width: 0,
                height: 0
              )
              popover.permittedArrowDirections = []
            }
            presenter.present(vc, animated: true) {
              result(true)
            }
          } else {
            result(false)
          }
        }
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
