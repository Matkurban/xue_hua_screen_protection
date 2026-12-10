import Cocoa

final class ScreenshotMonitor: NSObject {
    private let emitEvent: (ScreenProtectionEventTypeMessage, [String: Any?]) -> Void
    private var metadataQuery: NSMetadataQuery?
    private var knownCaptureFiles: Set<String> = []
    private var initialQueryCompleted: Bool = false
    private var pasteboardPollTimer: Timer?
    private var lastPasteboardChangeCount: Int = NSPasteboard.general.changeCount

    init(emitEvent: @escaping (ScreenProtectionEventTypeMessage, [String: Any?]) -> Void) {
        self.emitEvent = emitEvent
        super.init()
    }

    deinit {
        stop()
    }

    func start() {
        stop()
        startScreenshotMetadataQuery()
        lastPasteboardChangeCount = NSPasteboard.general.changeCount
        pasteboardPollTimer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { [weak self] _ in
            self?.checkPasteboardForScreenshot()
        }
    }

    func stop() {
        NotificationCenter.default.removeObserver(self)
        metadataQuery?.stop()
        metadataQuery = nil
        pasteboardPollTimer?.invalidate()
        pasteboardPollTimer = nil
        initialQueryCompleted = false
    }

    private func startScreenshotMetadataQuery() {
        let query = NSMetadataQuery()
        query.predicate = NSPredicate(format: "kMDItemIsScreenCapture == 1")
        query.searchScopes = [NSMetadataQueryUserHomeScope]

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleMetadataQueryDidFinishGathering(_:)),
            name: .NSMetadataQueryDidFinishGathering,
            object: query
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleMetadataQueryDidUpdate(_:)),
            name: .NSMetadataQueryDidUpdate,
            object: query
        )

        metadataQuery = query
        DispatchQueue.main.async {
            query.start()
        }
    }

    @objc private func handleMetadataQueryDidFinishGathering(_ notification: Notification) {
        guard let query = notification.object as? NSMetadataQuery else { return }
        query.disableUpdates()
        for item in query.results as? [NSMetadataItem] ?? [] {
            if let path = item.value(forAttribute: NSMetadataItemPathKey) as? String {
                knownCaptureFiles.insert(path)
            }
        }
        initialQueryCompleted = true
        query.enableUpdates()
    }

    @objc private func handleMetadataQueryDidUpdate(_ notification: Notification) {
        guard initialQueryCompleted,
              let userInfo = notification.userInfo
        else { return }

        let addedItems = (userInfo[NSMetadataQueryUpdateAddedItemsKey] as? [NSMetadataItem]) ?? []
        for item in addedItems {
            let path = (item.value(forAttribute: NSMetadataItemPathKey) as? String) ?? UUID().uuidString
            if !knownCaptureFiles.contains(path) {
                knownCaptureFiles.insert(path)
                emitEvent(.screenshotTaken, ["source": "NSMetadataQuery_kMDItemIsScreenCapture"])
                break
            }
        }
    }

    private func checkPasteboardForScreenshot() {
        let pasteboard = NSPasteboard.general
        let changeCount = pasteboard.changeCount
        guard changeCount != lastPasteboardChangeCount else { return }
        lastPasteboardChangeCount = changeCount

        let screenshotHints: Set<NSPasteboard.PasteboardType> = [
            NSPasteboard.PasteboardType("com.apple.screen-capture.internal"),
            NSPasteboard.PasteboardType("com.apple.screenshot"),
        ]
        guard let items = pasteboard.pasteboardItems else { return }
        for item in items {
            if item.types.contains(where: { screenshotHints.contains($0) }) {
                emitEvent(.screenshotTaken, ["source": "NSPasteboard_screen_capture"])
                return
            }
        }
    }
}
