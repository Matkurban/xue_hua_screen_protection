import Flutter
import UIKit

/// iOS implementation of `xue_hua_screen_protection` powered by Pigeon.
public class XueHuaScreenProtectionPlugin: NSObject, FlutterPlugin, ScreenProtectionHostApi {
  private var flutterApi: ScreenProtectionFlutterApi?
  private let windowProtector: SecureWindowProtector
  private lazy var overlayController: PrivacyOverlayController = PrivacyOverlayController(
    windowProvider: { [weak self] in self?.windowProtector.activeKeyWindow() },
    viewFactory: PrivacyOverlayViewFactory(),
    emitEvent: { [weak self] type, metadata in
      self?.emitEvent(type: type, metadata: metadata)
    }
  )
  private lazy var captureMonitor: SystemCaptureMonitor = SystemCaptureMonitor(
    overlayController: overlayController,
    windowProtector: windowProtector,
    emitEvent: { [weak self] type, metadata in
      self?.emitEvent(type: type, metadata: metadata)
    }
  )

  public override init() {
    self.windowProtector = SecureWindowProtector()
    super.init()
  }

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = XueHuaScreenProtectionPlugin()
    instance.flutterApi = ScreenProtectionFlutterApi(binaryMessenger: registrar.messenger())
    registrar.publish(instance)
    ScreenProtectionHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: instance)
    instance.captureMonitor.start()
  }

  public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
    ScreenProtectionHostApiSetup.setUp(binaryMessenger: registrar.messenger(), api: nil)
    flutterApi = nil
    captureMonitor.stop()
    overlayController.cleanup()
    windowProtector.pruneStaleWindows()
  }

  deinit {
    captureMonitor.stop()
  }

  // MARK: - ScreenProtectionHostApi (Pigeon)

  func setSecureScreen(enabled: Bool) throws -> Bool {
    windowProtector.setSecureScreen(enabled: enabled)
    return true
  }

  func isSecureScreenEnabled() throws -> Bool {
    return windowProtector.isSecureScreenEnabled
  }

  func configureAppSwitcherProtection(config: ScreenProtectionMaskConfigMessage) throws -> Bool {
    overlayController.updateConfig(MaskOverlayConfig.from(message: config))
    return true
  }

  func configureWebProtection(config: WebProtectionConfigMessage) throws -> Bool {
    return false
  }

  func isScreenBeingRecorded() throws -> Bool {
    return UIScreen.main.isCaptured
  }

  func getProtectionStatus() throws -> ScreenProtectionStatusMessage {
    return ScreenProtectionStatusMessage(
      isSecureScreenEnabled: windowProtector.isSecureScreenEnabled,
      isAppSwitcherMaskEnabled: overlayController.config.isActive,
      isScreenBeingRecorded: UIScreen.main.isCaptured,
      isMaskCurrentlyVisible: overlayController.isVisible,
      platform: "ios"
    )
  }

  func getCapabilities() throws -> ScreenProtectionCapabilitiesMessage {
    let version = UIDevice.current.systemVersion
    return ScreenProtectionCapabilitiesMessage(
      platform: "ios",
      osVersion: "iOS \(version)",
      supportsHardwareAntiScreenshot: true,
      supportsHardwareAntiRecording: true,
      supportsScreenshotDetection: true,
      supportsRecordingDetection: true,
      supportsNativeAppSwitcherMask: true,
      supportsNativeBlurEffect: true,
      limitations: [
        "iOS notifies screenshot events after capture; enableSecureScreen() excludes window layers from screenshots and screen recordings via CoreAnimation secure canvas layers."
      ]
    )
  }

  func showPrivacyMask() throws -> Bool {
    overlayController.setVisible(true, reason: "manual")
    return true
  }

  func hidePrivacyMask() throws -> Bool {
    overlayController.setVisible(false, reason: "manual")
    return true
  }

  // MARK: - Event Emission

  private func emitEvent(type: ScreenProtectionEventTypeMessage, metadata: [String: Any?] = [:]) {
    let message = ScreenProtectionEventMessage(
      type: type,
      timestamp: Int64(Date().timeIntervalSince1970 * 1000),
      platform: "ios",
      isCaptured: UIScreen.main.isCaptured,
      metadata: metadata
    )
    DispatchQueue.main.async { [weak self] in
      self?.flutterApi?.onProtectionEvent(event: message) { _ in }
    }
  }
}
