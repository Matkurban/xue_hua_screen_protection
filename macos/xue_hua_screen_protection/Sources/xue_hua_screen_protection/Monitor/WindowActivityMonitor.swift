import Cocoa

final class WindowActivityMonitor: NSObject {
    private let windowProtector: WindowSharingProtector
    private let overlayController: PrivacyOverlayController
    private var isObserving: Bool = false

    init(
        windowProtector: WindowSharingProtector,
        overlayController: PrivacyOverlayController
    ) {
        self.windowProtector = windowProtector
        self.overlayController = overlayController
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
            selector: #selector(handleAppWillResignActive),
            name: NSApplication.willResignActiveNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleAppDidBecomeActive),
            name: NSApplication.didBecomeActiveNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleWindowDidResignKey(_:)),
            name: NSWindow.didResignKeyNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(handleWindowDidBecomeKey(_:)),
            name: NSWindow.didBecomeKeyNotification,
            object: nil
        )
    }

    func stop() {
        guard isObserving else { return }
        isObserving = false
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func handleAppWillResignActive() {
        guard overlayController.config.isActive else { return }
        overlayController.setAutoVisible(true, reason: "app_will_resign_active")
    }

    @objc private func handleAppDidBecomeActive() {
        overlayController.setAutoVisible(false, reason: "app_did_become_active")
        windowProtector.reapplyIfEnabled()
    }

    @objc private func handleWindowDidResignKey(_ notification: Notification) {
        guard let window = notification.object as? NSWindow,
              window === windowProtector.primaryWindow()
        else { return }
        let config = overlayController.config
        if config.isActive && config.protectOnWindowBlur {
            overlayController.setAutoVisible(true, reason: "window_resigned_key")
        }
    }

    @objc private func handleWindowDidBecomeKey(_ notification: Notification) {
        guard let window = notification.object as? NSWindow,
              window === windowProtector.primaryWindow()
        else { return }
        overlayController.setAutoVisible(false, reason: "window_became_key")
        windowProtector.reapplyIfEnabled()
    }
}
