import Cocoa

final class PrivacyOverlayController {
    private let windowProvider: () -> NSWindow?
    private let viewFactory: PrivacyOverlayViewFactory
    private let emitEvent: (ScreenProtectionEventTypeMessage, [String: Any?]) -> Void

    private(set) var config: MaskOverlayConfig = MaskOverlayConfig()
    private(set) var isVisible: Bool = false
    private var privacyOverlayView: NSView?

    init(
        windowProvider: @escaping () -> NSWindow?,
        viewFactory: PrivacyOverlayViewFactory,
        emitEvent: @escaping (ScreenProtectionEventTypeMessage, [String: Any?]) -> Void
    ) {
        self.windowProvider = windowProvider
        self.viewFactory = viewFactory
        self.emitEvent = emitEvent
    }

    func updateConfig(_ newConfig: MaskOverlayConfig) {
        config = newConfig
        let updateBlock = { [weak self] in
            guard let self = self else { return }
            if !self.config.isActive {
                self.setVisibleOnMain(false, reason: "config_disabled")
                self.invalidateCachedOverlay()
            } else if self.isVisible {
                self.invalidateCachedOverlay()
                self.isVisible = false
                self.setVisibleOnMain(true, reason: "config_updated")
            } else {
                self.invalidateCachedOverlay()
            }
        }
        if Thread.isMainThread {
            updateBlock()
        } else {
            DispatchQueue.main.async(execute: updateBlock)
        }
    }

    func setVisible(_ visible: Bool, reason: String) {
        if Thread.isMainThread {
            setVisibleOnMain(visible, reason: reason)
        } else {
            DispatchQueue.main.async { [weak self] in
                self?.setVisibleOnMain(visible, reason: reason)
            }
        }
    }

    func cleanup() {
        let cleanupBlock = { [weak self] in
            guard let self = self else { return }
            self.invalidateCachedOverlay()
            self.isVisible = false
        }
        if Thread.isMainThread {
            cleanupBlock()
        } else {
            DispatchQueue.main.async(execute: cleanupBlock)
        }
    }

    private func invalidateCachedOverlay() {
        privacyOverlayView?.removeFromSuperview()
        privacyOverlayView = nil
    }

    private func setVisibleOnMain(_ visible: Bool, reason: String) {
        guard let window = windowProvider(),
              let contentView = window.contentView
        else {
            if !visible {
                invalidateCachedOverlay()
                isVisible = false
            }
            return
        }

        if visible {
            if privacyOverlayView == nil {
                let overlay = viewFactory.build(frame: contentView.bounds, config: config)
                overlay.isHidden = false
                contentView.addSubview(overlay, positioned: .above, relativeTo: nil)
                privacyOverlayView = overlay
            } else if let overlay = privacyOverlayView {
                overlay.frame = contentView.bounds
                overlay.isHidden = false
                contentView.addSubview(overlay, positioned: .above, relativeTo: nil)
            }
            privacyOverlayView?.frame = contentView.bounds
            if !isVisible {
                isVisible = true
                emitEvent(.maskShown, ["reason": reason])
            }
        } else {
            privacyOverlayView?.isHidden = true
            if isVisible {
                isVisible = false
                emitEvent(.maskHidden, ["reason": reason])
            }
        }
    }
}
