package com.kurban.xue_hua_screen_protection.monitor

import android.os.Handler
import android.os.Looper
import com.kurban.xue_hua_screen_protection.ScreenProtectionEventMessage
import com.kurban.xue_hua_screen_protection.ScreenProtectionEventTypeMessage
import com.kurban.xue_hua_screen_protection.ScreenProtectionFlutterApi

private const val SCREENSHOT_DEBOUNCE_MS = 1200L

internal class CaptureEventDispatcher(
    private val isCapturedProvider: () -> Boolean
) {
    private val mainHandler: Handler by lazy(LazyThreadSafetyMode.NONE) {
        Handler(Looper.getMainLooper())
    }
    private var flutterApi: ScreenProtectionFlutterApi? = null
    private var lastScreenshotTimestamp: Long = 0L

    fun attach(api: ScreenProtectionFlutterApi?) {
        flutterApi = api
    }

    fun detach() {
        flutterApi = null
    }

    fun emitScreenshotDetected(source: String) {
        val now = System.currentTimeMillis()
        if (now - lastScreenshotTimestamp < SCREENSHOT_DEBOUNCE_MS) {
            return
        }
        lastScreenshotTimestamp = now
        emitEvent(
            type = ScreenProtectionEventTypeMessage.SCREENSHOT_TAKEN,
            metadata = mapOf("source" to source)
        )
    }

    fun emitEvent(
        type: ScreenProtectionEventTypeMessage,
        metadata: Map<String, Any?> = emptyMap()
    ) {
        val message = ScreenProtectionEventMessage(
            type = type,
            timestamp = System.currentTimeMillis(),
            platform = "android",
            isCaptured = isCapturedProvider(),
            metadata = metadata
        )
        mainHandler.post {
            flutterApi?.onProtectionEvent(message) { }
        }
    }
}
