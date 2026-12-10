import Cocoa
import FlutterMacOS

final class WindowSharingProtector {
    private weak var registrar: FlutterPluginRegistrar?
    private var secureScreenEnabledState: Bool = false

    var isSecureScreenEnabled: Bool {
        return secureScreenEnabledState
    }

    func attach(registrar: FlutterPluginRegistrar?) {
        self.registrar = registrar
    }

    func detach() {
        registrar = nil
    }

    func targetWindows() -> [NSWindow] {
        var windows = NSApplication.shared.windows
        if let viewWindow = registrar?.view?.window, !windows.contains(viewWindow) {
            windows.append(viewWindow)
        }
        return windows
    }

    func primaryWindow() -> NSWindow? {
        if let viewWindow = registrar?.view?.window {
            return viewWindow
        }
        return NSApplication.shared.mainWindow ?? NSApplication.shared.windows.first
    }

    func setSecureScreen(enabled: Bool) {
        secureScreenEnabledState = enabled
        if Thread.isMainThread {
            applyWindowSharingType(enabled: secureScreenEnabledState)
        } else {
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.applyWindowSharingType(enabled: self.secureScreenEnabledState)
            }
        }
    }

    func reapplyIfEnabled() {
        guard secureScreenEnabledState else { return }
        applyWindowSharingType(enabled: true)
    }

    private func applyWindowSharingType(enabled: Bool) {
        secureScreenEnabledState = enabled
        let sharingType: NSWindow.SharingType = enabled ? .none : .readOnly
        for window in targetWindows() {
            window.sharingType = sharingType
        }
    }
}
