package com.kurban.xue_hua_screen_protection

import android.app.Activity
import android.os.Build
import android.view.WindowManager
import com.kurban.xue_hua_screen_protection.config.MaskOverlayConfig
import com.kurban.xue_hua_screen_protection.monitor.ActivityVisibilityMonitor
import com.kurban.xue_hua_screen_protection.monitor.CaptureEventDispatcher
import com.kurban.xue_hua_screen_protection.monitor.RecordingMonitor
import com.kurban.xue_hua_screen_protection.monitor.ScreenshotMonitor
import com.kurban.xue_hua_screen_protection.overlay.PrivacyMaskController
import com.kurban.xue_hua_screen_protection.overlay.PrivacyOverlayViewFactory
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding

/**
 * Android implementation of `xue_hua_screen_protection` powered by Pigeon.
 */
class XueHuaScreenProtectionPlugin :
    FlutterPlugin,
    ScreenProtectionHostApi,
    ActivityAware {

    private var activity: Activity? = null
    private var secureScreenEnabledState: Boolean = false

    private val eventDispatcher: CaptureEventDispatcher = CaptureEventDispatcher(
        isCapturedProvider = { recordingMonitor.isRecording }
    )
    private val recordingMonitor: RecordingMonitor = RecordingMonitor(eventDispatcher)
    private val screenshotMonitor: ScreenshotMonitor = ScreenshotMonitor(eventDispatcher)
    private val maskController: PrivacyMaskController = PrivacyMaskController(
        viewFactory = PrivacyOverlayViewFactory(),
        eventDispatcher = eventDispatcher
    )
    private val visibilityMonitor: ActivityVisibilityMonitor =
        ActivityVisibilityMonitor(maskController)

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        val context = flutterPluginBinding.applicationContext
        ScreenProtectionHostApi.setUp(flutterPluginBinding.binaryMessenger, this)
        eventDispatcher.attach(ScreenProtectionFlutterApi(flutterPluginBinding.binaryMessenger))
        recordingMonitor.start(context)
        screenshotMonitor.start(context)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        detachActivity(forConfigChanges = false)
        recordingMonitor.stop()
        screenshotMonitor.stop()
        ScreenProtectionHostApi.setUp(binding.binaryMessenger, null)
        eventDispatcher.detach()
    }

    // -------------------------------------------------------------------------
    // ScreenProtectionHostApi (Pigeon)
    // -------------------------------------------------------------------------

    override fun setSecureScreen(enabled: Boolean): Boolean {
        return applySecureScreenFlag(enabled)
    }

    override fun isSecureScreenEnabled(): Boolean {
        return secureScreenEnabledState
    }

    override fun configureAppSwitcherProtection(
        config: ScreenProtectionMaskConfigMessage
    ): Boolean {
        val updated = maskController.currentConfig.updatedFrom(config)
        maskController.updateConfig(updated)
        return true
    }

    override fun configureWebProtection(config: WebProtectionConfigMessage): Boolean {
        return false
    }

    override fun isScreenBeingRecorded(): Boolean {
        return recordingMonitor.queryRecordingState()
    }

    override fun getProtectionStatus(): ScreenProtectionStatusMessage {
        val isRecording = recordingMonitor.queryRecordingState()
        return ScreenProtectionStatusMessage(
            isSecureScreenEnabled = secureScreenEnabledState,
            isAppSwitcherMaskEnabled = maskController.currentConfig.isActive,
            isScreenBeingRecorded = isRecording,
            isMaskCurrentlyVisible = maskController.isVisible,
            platform = "android"
        )
    }

    override fun getCapabilities(): ScreenProtectionCapabilitiesMessage {
        val sdkInt = Build.VERSION.SDK_INT
        val release = Build.VERSION.RELEASE ?: "unknown"
        val limitations = mutableListOf<String>()
        if (sdkInt < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            limitations.add(
                "Android < 14 uses MediaStore ContentObserver for screenshot detection instead of Activity.ScreenCaptureCallback."
            )
        }
        if (sdkInt < Build.VERSION_CODES.S) {
            limitations.add(
                "Android < 12 does not support RenderEffect window blur; privacy mask uses styled translucent/solid overlay."
            )
        }
        return ScreenProtectionCapabilitiesMessage(
            platform = "android",
            osVersion = "Android $release (API $sdkInt)",
            supportsHardwareAntiScreenshot = true,
            supportsHardwareAntiRecording = true,
            supportsScreenshotDetection = true,
            supportsRecordingDetection = true,
            supportsNativeAppSwitcherMask = true,
            supportsNativeBlurEffect = sdkInt >= Build.VERSION_CODES.S,
            limitations = limitations
        )
    }

    override fun showPrivacyMask(): Boolean {
        maskController.setManualVisible(true)
        return true
    }

    override fun hidePrivacyMask(): Boolean {
        maskController.setManualVisible(false)
        return true
    }

    // -------------------------------------------------------------------------
    // ActivityAware
    // -------------------------------------------------------------------------

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        detachActivity(forConfigChanges = true)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivity() {
        detachActivity(forConfigChanges = false)
    }

    private fun attachActivity(newActivity: Activity) {
        activity = newActivity
        maskController.attachActivity(newActivity)
        visibilityMonitor.attachActivity(newActivity)
        if (secureScreenEnabledState) {
            applySecureScreenFlag(true)
        }
        screenshotMonitor.attachActivity(newActivity)
        recordingMonitor.attachActivity(newActivity)
    }

    private fun detachActivity(forConfigChanges: Boolean) {
        val current = activity ?: return
        screenshotMonitor.detachActivity(current)
        recordingMonitor.detachActivity(current, forConfigChanges = forConfigChanges)
        visibilityMonitor.detachActivity()
        maskController.detachActivity(current, forConfigChanges = forConfigChanges)
        activity = null
    }

    private fun applySecureScreenFlag(enabled: Boolean): Boolean {
        secureScreenEnabledState = enabled
        val currentActivity = activity ?: return true
        currentActivity.runOnUiThread {
            if (secureScreenEnabledState) {
                currentActivity.window?.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            } else {
                currentActivity.window?.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
        }
        return true
    }
}
