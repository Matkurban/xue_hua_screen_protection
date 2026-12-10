package com.kurban.xue_hua_screen_protection.monitor

import android.app.Activity
import android.app.Application
import android.os.Bundle
import android.view.ViewTreeObserver
import com.kurban.xue_hua_screen_protection.overlay.PrivacyMaskController

internal class ActivityVisibilityMonitor(
    private val maskController: PrivacyMaskController
) : Application.ActivityLifecycleCallbacks {

    private var trackedActivity: Activity? = null
    private var windowFocusListener: ViewTreeObserver.OnWindowFocusChangeListener? = null

    fun attachActivity(targetActivity: Activity) {
        detachActivity()
        trackedActivity = targetActivity
        targetActivity.application.registerActivityLifecycleCallbacks(this)
        registerWindowFocusListener(targetActivity)
    }

    fun detachActivity() {
        val current = trackedActivity ?: return
        unregisterWindowFocusListener(current)
        current.application.unregisterActivityLifecycleCallbacks(this)
        trackedActivity = null
    }

    private fun registerWindowFocusListener(targetActivity: Activity) {
        val decorView = targetActivity.window?.decorView ?: return
        val listener = ViewTreeObserver.OnWindowFocusChangeListener { hasFocus ->
            val config = maskController.currentConfig
            if (!config.isActive) {
                return@OnWindowFocusChangeListener
            }
            if (!hasFocus && config.protectOnWindowBlur) {
                maskController.setVisible(true, reason = "window_focus_lost")
            } else if (hasFocus) {
                maskController.setVisible(false, reason = "window_focus_gained")
            }
        }
        decorView.viewTreeObserver.addOnWindowFocusChangeListener(listener)
        windowFocusListener = listener
    }

    private fun unregisterWindowFocusListener(targetActivity: Activity) {
        val listener = windowFocusListener ?: return
        val decorView = targetActivity.window?.decorView
        try {
            decorView?.viewTreeObserver?.removeOnWindowFocusChangeListener(listener)
        } catch (_: Throwable) {
        } finally {
            windowFocusListener = null
        }
    }

    override fun onActivityPaused(pausedActivity: Activity) {
        if (pausedActivity === trackedActivity && maskController.currentConfig.isActive) {
            maskController.setVisible(true, reason = "activity_paused")
        }
    }

    override fun onActivityResumed(resumedActivity: Activity) {
        if (resumedActivity === trackedActivity) {
            maskController.setVisible(false, reason = "activity_resumed")
        }
    }

    override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) {}
    override fun onActivityStarted(activity: Activity) {}
    override fun onActivityStopped(activity: Activity) {}
    override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) {}
    override fun onActivityDestroyed(activity: Activity) {}
}
