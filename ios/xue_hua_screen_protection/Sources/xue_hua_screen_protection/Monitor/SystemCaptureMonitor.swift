import UIKit

final class SystemCaptureMonitor: NSObject {
  private let overlayController: PrivacyOverlayController
  private let windowProtector: SecureWindowProtector
  private let emitEvent: (ScreenProtectionEventTypeMessage, [String: Any?]) -> Void
  private var isObserving: Bool = false

  init(
    overlayController: PrivacyOverlayController,
    windowProtector: SecureWindowProtector,
    emitEvent: @escaping (ScreenProtectionEventTypeMessage, [String: Any?]) -> Void
  ) {
    self.overlayController = overlayController
    self.windowProtector = windowProtector
    self.emitEvent = emitEvent
    super.init()
  }

  deinit {
    stop()
  }

  func start() {
    guard !isObserving else { return }
    isObserving = true
    let center = NotificationCenter.default
    center.addObserver(
      self,
      selector: #selector(handleUserDidTakeScreenshot),
      name: UIApplication.userDidTakeScreenshotNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(handleCapturedDidChange),
      name: UIScreen.capturedDidChangeNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(handleWillResignActive),
      name: UIApplication.willResignActiveNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(handleDidEnterBackground),
      name: UIApplication.didEnterBackgroundNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(handleDidBecomeActive),
      name: UIApplication.didBecomeActiveNotification,
      object: nil
    )
    center.addObserver(
      self,
      selector: #selector(handleWindowDidBecomeVisible),
      name: UIWindow.didBecomeVisibleNotification,
      object: nil
    )
  }

  func stop() {
    guard isObserving else { return }
    isObserving = false
    NotificationCenter.default.removeObserver(self)
  }

  @objc private func handleUserDidTakeScreenshot() {
    emitEvent(.screenshotTaken, ["source": "UIApplication.userDidTakeScreenshotNotification"])
  }

  @objc private func handleCapturedDidChange() {
    let captured = windowProtector.isAnyScreenCaptured()
    emitEvent(
      captured ? .recordingStarted : .recordingStopped,
      ["source": "UIScreen.capturedDidChangeNotification"]
    )
  }

  @objc private func handleWillResignActive() {
    let config = overlayController.config
    guard config.isActive && config.protectOnWindowBlur else { return }
    overlayController.setAutoVisible(true, reason: "will_resign_active")
  }

  @objc private func handleDidEnterBackground() {
    guard overlayController.config.isActive else { return }
    overlayController.setAutoVisible(true, reason: "did_enter_background")
  }

  @objc private func handleDidBecomeActive() {
    overlayController.setAutoVisible(false, reason: "did_become_active")
    windowProtector.reapplyIfEnabled()
  }

  @objc private func handleWindowDidBecomeVisible() {
    windowProtector.reapplyIfEnabled()
    overlayController.reattachIfNeeded()
  }
}
