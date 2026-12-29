import Cocoa

final class PrivacyOverlayController {
    private let windowProvider: () -> NSWindow?
    private let viewFactory: PrivacyOverlayViewFactory
    private let emitEvent: (ScreenProtectionEventTypeMessage, [String: Any?]) -> Void

    private(set) var config: MaskOverlayConfig = MaskOverlayConfig()
    private(set) var isVisible: Bool = false
    private var manualMaskRequested: Bool = false
    private var autoMaskRequested: Bool = false
    private var privacyOverlayView: NSView?

    private var effectiveConfig: MaskOverlayConfig {
        return config.isActive ? config : MaskOverlayConfig()
    }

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
                self.autoMaskRequested = false
                self.reconcileOnMain(reason: "config_disabled")
                if !self.manualMaskRequested {
                    self.invalidateCachedOverlay()
                } else if self.isVisible {
                    self.invalidateCachedOverlay()
                    self.isVisible = false
                    self.reconcileOnMain(reason: "config_updated")
                }
            } else if self.isVisible {
                self.invalidateCachedOverlay()
                self.isVisible = false
                self.reconcileOnMain(reason: "config_updated")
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

    func setManualVisible(_ visible: Bool) {
        let block = { [weak self] in
            guard let self = self else { return }
            self.manualMaskRequested = visible
            if !visible {
                self.autoMaskRequested = false
            }
            self.reconcileOnMain(reason: "manual")
        }
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async(execute: block)
        }
    }

    func setAutoVisible(_ visible: Bool, reason: String) {
        let block = { [weak self] in
            guard let self = self else { return }
            self.autoMaskRequested = visible
            self.reconcileOnMain(reason: reason)
        }
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async(execute: block)
        }
    }

    func cleanup() {
        let cleanupBlock = { [weak self] in
            guard let self = self else { return }
            self.manualMaskRequested = false
            self.autoMaskRequested = false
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

    private func reconcileOnMain(reason: String) {
        let shouldShow = manualMaskRequested || autoMaskRequested
        guard let window = windowProvider(),
              let contentView = window.contentView
        else {
            if !shouldShow {
                invalidateCachedOverlay()
                isVisible = false
            }
            return
        }

        if shouldShow {
            let renderConfig = effectiveConfig
            if privacyOverlayView == nil {
                let overlay = viewFactory.build(frame: contentView.bounds, config: renderConfig)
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
