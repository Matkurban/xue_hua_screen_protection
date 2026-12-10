import Cocoa
import CoreGraphics

final class RecordingMonitor {
    private let emitEvent: (ScreenProtectionEventTypeMessage, [String: Any?]) -> Void
    private var recordingPollTimer: Timer?
    private(set) var isRecording: Bool = false

    init(emitEvent: @escaping (ScreenProtectionEventTypeMessage, [String: Any?]) -> Void) {
        self.emitEvent = emitEvent
    }

    deinit {
        stop()
    }

    func start() {
        stop()
        recordingPollTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            self?.checkRecordingState(emitIfChanged: true)
        }
    }

    func stop() {
        recordingPollTimer?.invalidate()
        recordingPollTimer = nil
    }

    func queryRecordingState() -> Bool {
        checkRecordingState(emitIfChanged: false)
        return isRecording
    }

    private func checkRecordingState(emitIfChanged: Bool) {
        let recordingDetected = detectScreenRecording()
        if emitIfChanged, recordingDetected != isRecording {
            isRecording = recordingDetected
            emitEvent(
                recordingDetected ? .recordingStarted : .recordingStopped,
                ["source": "CGWindowList_and_capture_helpers"]
            )
        } else {
            isRecording = recordingDetected
        }
    }

    private func detectScreenRecording() -> Bool {
        let captureBundleIds: Set<String> = [
            "com.apple.screencaptureui",
            "com.apple.screenshot.system",
            "com.apple.replaykit.rpbroadcastactivityremoteviewextension",
            "com.apple.controlcenter.screenrecordingindicator",
        ]
        for app in NSWorkspace.shared.runningApplications {
            let bundleId = (app.bundleIdentifier ?? "").lowercased()
            if captureBundleIds.contains(bundleId) {
                return true
            }
        }

        let options = CGWindowListOption(arrayLiteral: .optionOnScreenOnly, .excludeDesktopElements)
        guard let infoList = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
            return false
        }
        for info in infoList {
            let owner = ((info[kCGWindowOwnerName as String] as? String) ?? "").lowercased()
            let windowName = ((info[kCGWindowName as String] as? String) ?? "").lowercased()
            if owner.contains("screencapture")
                || owner.contains("screenshot")
                || owner == "replaykituiagent"
                || windowName.contains("screen recording")
                || windowName.contains("screen capture")
                || (owner.contains("quicktime") && (windowName.contains("record") || windowName.contains("movie recording")))
            {
                return true
            }
        }
        return false
    }
}
