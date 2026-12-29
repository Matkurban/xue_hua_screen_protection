package com.kurban.xue_hua_screen_protection.monitor

import android.app.Activity
import android.content.Context
import android.hardware.display.DisplayManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.Display
import android.view.WindowManager
import com.kurban.xue_hua_screen_protection.ScreenProtectionEventTypeMessage
import java.util.function.Consumer

internal class RecordingMonitor(
    private val eventDispatcher: CaptureEventDispatcher
) : DisplayManager.DisplayListener {

    private val mainHandler: Handler by lazy(LazyThreadSafetyMode.NONE) {
        Handler(Looper.getMainLooper())
    }
    private var displayManager: DisplayManager? = null
    private var screenRecordingCallbackObj: Any? = null

    private var api35RecordingActive: Boolean = false
    private var virtualDisplayRecordingActive: Boolean = false
    private var combinedRecordingState: Boolean = false

    val isRecording: Boolean
        get() = combinedRecordingState

    fun start(context: Context) {
        displayManager = context.getSystemService(Context.DISPLAY_SERVICE) as? DisplayManager
        displayManager?.registerDisplayListener(this, mainHandler)
        refreshVirtualDisplayState(emitIfChanged = false)
    }

    fun stop() {
        displayManager?.unregisterDisplayListener(this)
        displayManager = null
        api35RecordingActive = false
        virtualDisplayRecordingActive = false
        combinedRecordingState = false
    }

    fun attachActivity(targetActivity: Activity) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            try {
                val consumer = Consumer<Int> { state ->
                    api35RecordingActive = state == WindowManager.SCREEN_RECORDING_STATE_VISIBLE
                    reconcileRecordingState(source = "WindowManager_API35", emitIfChanged = true)
                }
                val initialState = targetActivity.windowManager.addScreenRecordingCallback(
                    targetActivity.mainExecutor,
                    consumer
                )
                screenRecordingCallbackObj = consumer
                api35RecordingActive = initialState == WindowManager.SCREEN_RECORDING_STATE_VISIBLE
                reconcileRecordingState(
                    source = "WindowManager_API35_Initial",
                    emitIfChanged = true
                )
            } catch (_: Throwable) {
                // Fallback to DisplayManager listener.
            }
        }
    }

    fun detachActivity(targetActivity: Activity, forConfigChanges: Boolean = false) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            @Suppress("UNCHECKED_CAST")
            val consumer = screenRecordingCallbackObj as? Consumer<Int> ?: return
            try {
                targetActivity.windowManager.removeScreenRecordingCallback(consumer)
            } catch (_: Throwable) {
            } finally {
                screenRecordingCallbackObj = null
                if (!forConfigChanges) {
                    api35RecordingActive = false
                    reconcileRecordingState(source = "ActivityDetached", emitIfChanged = false)
                }
            }
        }
    }

    fun queryRecordingState(): Boolean {
        refreshVirtualDisplayState(emitIfChanged = false)
        return combinedRecordingState
    }

    override fun onDisplayAdded(displayId: Int) {
        refreshVirtualDisplayState(emitIfChanged = true)
    }

    override fun onDisplayRemoved(displayId: Int) {
        refreshVirtualDisplayState(emitIfChanged = true)
    }

    override fun onDisplayChanged(displayId: Int) {
        refreshVirtualDisplayState(emitIfChanged = true)
    }

    private fun refreshVirtualDisplayState(emitIfChanged: Boolean) {
        val manager = displayManager ?: return
        val displays = manager.displays
        var suspiciousDisplayFound = false
        for (display in displays) {
            if (display.displayId == Display.DEFAULT_DISPLAY) continue
            val name = (display.name ?: "").lowercase()
            val isVirtualOrMirror =
                name.contains("record") ||
                    name.contains("screencast") ||
                    name.contains("scrcpy") ||
                    name.contains("virtual") ||
                    name.contains("capture") ||
                    name.contains("mirror")
            if (isVirtualOrMirror) {
                suspiciousDisplayFound = true
                break
            }
        }
        virtualDisplayRecordingActive = suspiciousDisplayFound
        reconcileRecordingState(source = "DisplayManager", emitIfChanged = emitIfChanged)
    }

    private fun reconcileRecordingState(source: String, emitIfChanged: Boolean) {
        val nextCombined = api35RecordingActive || virtualDisplayRecordingActive
        if (combinedRecordingState == nextCombined) return
        combinedRecordingState = nextCombined
        if (emitIfChanged) {
            eventDispatcher.emitEvent(
                type = if (nextCombined) {
                    ScreenProtectionEventTypeMessage.RECORDING_STARTED
                } else {
                    ScreenProtectionEventTypeMessage.RECORDING_STOPPED
                },
                metadata = mapOf("source" to source)
            )
        }
    }
}
