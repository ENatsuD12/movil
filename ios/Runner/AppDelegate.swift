import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var privacyOverlay: UIView?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let launched = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    registerPrivacyObservers()
    return launched
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  // Capa de privacidad: oculta el contenido de la app en el selector de
  // apps y en capturas mientras la app no está activa.
  private func registerPrivacyObservers() {
    let center = NotificationCenter.default
    center.addObserver(
      self,
      selector: #selector(showPrivacyOverlay),
      name: UIApplication.willResignActiveNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(hidePrivacyOverlay),
      name: UIApplication.didBecomeActiveNotification,
      object: nil
    )
  }

  @objc private func showPrivacyOverlay() {
    guard privacyOverlay == nil, let window = keyWindow else { return }
    let overlay = UIVisualEffectView(effect: UIBlurEffect(style: .regular))
    overlay.frame = window.bounds
    overlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    overlay.isUserInteractionEnabled = true
    window.addSubview(overlay)
    privacyOverlay = overlay
  }

  @objc private func hidePrivacyOverlay() {
    privacyOverlay?.removeFromSuperview()
    privacyOverlay = nil
  }

  private var keyWindow: UIWindow? {
    let scenes = UIApplication.shared.connectedScenes.compactMap {
      $0 as? UIWindowScene
    }
    for scene in scenes {
      if let window = scene.windows.first(where: { $0.isKeyWindow }) {
        return window
      }
    }
    return scenes.first?.windows.first
  }
}
