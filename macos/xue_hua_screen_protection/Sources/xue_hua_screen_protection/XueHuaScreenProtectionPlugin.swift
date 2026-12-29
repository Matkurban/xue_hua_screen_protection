import Cocoa
import FlutterMacOS

/// macOS implementation of `xue_hua_screen_protection` powered by Pigeon.
public class XueHuaScreenProtectionPlugin: NSObject, FlutterPlugin, ScreenProtectionHostApi {
    private var flutterApi: ScreenProtectionFlutterApi?
    private let windowProtector: WindowSharingProtector
    private lazy var overlayController: PrivacyOverlayController = PrivacyOverlayController(
        windowProvider: { [weak self] in self?.windowProtector.primaryWindow() },
        viewFactory: PrivacyOverlayViewFactory(),
        emitEvent: { [weak self] type, metadata in
            self?.emitEvent(type: type, metadata: metadata)
        }
    )
    private lazy var screenshotMonitor: ScreenshotMonitor = ScreenshotMonitor { [weak self] type, metadata in
        self?.emitEvent(type: type, metadata: metadata)
    }
    private lazy var recordingMonitor: RecordingMonitor = RecordingMonitor { [weak self] type, metadata in
        self?.emitEvent(type: type, metadata: metadata)
    }
    private lazy var windowActivityMonitor: WindowActivityMonitor = WindowActivityMonitor(
        windowProtector: windowProtector,
        overlayController: overlayController
    )

    public override init() {
        self.windowProtector = WindowSharingProtector()
        super.init()
    }

    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = XueHuaScreenProtectionPlugin()
        instance.windowProtector.attach(registrar: registrar)
        instance.flutterApi = ScreenProtectionFlutterApi(binaryMessenger: registrar.messenger)
        registrar.publish(instance)
        ScreenProtectionHostApiSetup.setUp(binaryMessenger: registrar.messenger, api: instance)
        instance.windowActivityMonitor.start()
        instance.screenshotMonitor.start()
        instance.recordingMonitor.start()
    }

    public func detachFromEngine(for registrar: FlutterPluginRegistrar) {
        ScreenProtectionHostApiSetup.setUp(binaryMessenger: registrar.messenger, api: nil)
        flutterApi = nil
        screenshotMonitor.stop()
        recordingMonitor.stop()
        windowActivityMonitor.stop()
        overlayController.cleanup()
        windowProtector.detach()
    }

    deinit {
        screenshotMonitor.stop()
        recordingMonitor.stop()
        windowActivityMonitor.stop()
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
        return recordingMonitor.queryRecordingState()
    }

    func getProtectionStatus() throws -> ScreenProtectionStatusMessage {
        let recording = recordingMonitor.queryRecordingState()
        return ScreenProtectionStatusMessage(
            isSecureScreenEnabled: windowProtector.isSecureScreenEnabled,
            isAppSwitcherMaskEnabled: overlayController.config.isActive,
            isScreenBeingRecorded: recording,
            isMaskCurrentlyVisible: overlayController.isVisible,
            platform: "macos"
        )
    }

    func getCapabilities() throws -> ScreenProtectionCapabilitiesMessage {
        let osVersion = ProcessInfo.processInfo.operatingSystemVersionString
        return ScreenProtectionCapabilitiesMessage(
            platform: "macos",
            osVersion: "macOS \(osVersion)",
            supportsHardwareAntiScreenshot: true,
            supportsHardwareAntiRecording: true,
            supportsScreenshotDetection: true,
            supportsRecordingDetection: true,
            supportsNativeAppSwitcherMask: true,
            supportsNativeBlurEffect: true,
            limitations: [
                "macOS NSWindow.sharingType = .none excludes the application window from system screenshots, QuickTime recordings, and screen-sharing streams.",
            ]
        )
    }

    func showPrivacyMask() throws -> Bool {
        overlayController.setManualVisible(true)
        return true
    }

    func hidePrivacyMask() throws -> Bool {
        overlayController.setManualVisible(false)
        return true
    }

    // MARK: - Event Emission

    private func emitEvent(type: ScreenProtectionEventTypeMessage, metadata: [String: Any?] = [:]) {
        let message = ScreenProtectionEventMessage(
            type: type,
            timestamp: Int64(Date().timeIntervalSince1970 * 1000),
            platform: "macos",
            isCaptured: recordingMonitor.isRecording,
            metadata: metadata
        )
        DispatchQueue.main.async { [weak self] in
            self?.flutterApi?.onProtectionEvent(event: message) { _ in }
        }
    }
}
