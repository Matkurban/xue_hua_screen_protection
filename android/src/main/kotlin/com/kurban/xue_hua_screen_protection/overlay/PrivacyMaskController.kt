package com.kurban.xue_hua_screen_protection.overlay

import android.app.Activity
import android.graphics.RenderEffect
import android.graphics.Shader
import android.os.Build
import android.view.View
import android.view.ViewGroup
import android.widget.FrameLayout
import com.kurban.xue_hua_screen_protection.ScreenProtectionEventTypeMessage
import com.kurban.xue_hua_screen_protection.ScreenProtectionMaskStyleMessage
import com.kurban.xue_hua_screen_protection.config.MaskOverlayConfig
import com.kurban.xue_hua_screen_protection.monitor.CaptureEventDispatcher

private const val MASK_VIEW_TAG = "xue_hua_screen_protection_mask_overlay"

internal class PrivacyMaskController(
    private val viewFactory: PrivacyOverlayViewFactory,
    private val eventDispatcher: CaptureEventDispatcher
) {
    private var activity: Activity? = null
    private var config: MaskOverlayConfig = MaskOverlayConfig()
    private var manualMaskRequested: Boolean = false
    private var autoMaskRequested: Boolean = false
    private var isMaskCurrentlyVisible: Boolean = false

    val currentConfig: MaskOverlayConfig
        get() = config

    val isVisible: Boolean
        get() = isMaskCurrentlyVisible

    private val effectiveConfig: MaskOverlayConfig
        get() = if (config.isActive) config else MaskOverlayConfig()

    fun attachActivity(targetActivity: Activity) {
        activity = targetActivity
        if (manualMaskRequested || autoMaskRequested) {
            reconcileVisibility(reason = "activity_attached")
        }
    }

    fun detachActivity(targetActivity: Activity, forConfigChanges: Boolean = false) {
        val decorView = targetActivity.window?.decorView as? ViewGroup
        targetActivity.runOnUiThread {
            if (decorView != null) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    decorView.findViewById<View>(android.R.id.content)?.setRenderEffect(null)
                }
                val existing = decorView.findViewWithTag<View>(MASK_VIEW_TAG)
                if (existing != null) {
                    decorView.removeView(existing)
                }
            }
            if (!forConfigChanges) {
                autoMaskRequested = false
                if (isMaskCurrentlyVisible) {
                    isMaskCurrentlyVisible = false
                    eventDispatcher.emitEvent(
                        ScreenProtectionEventTypeMessage.MASK_HIDDEN,
                        mapOf("reason" to "detach")
                    )
                }
            } else {
                isMaskCurrentlyVisible = false
            }
        }
        if (activity === targetActivity) {
            activity = null
        }
    }

    fun updateConfig(newConfig: MaskOverlayConfig) {
        config = newConfig
        if (!config.isActive) {
            autoMaskRequested = false
            reconcileVisibility(reason = "config_disabled")
            if (!manualMaskRequested) {
                removeCachedOverlayView()
            } else if (isMaskCurrentlyVisible) {
                refreshVisibleMaskView()
            }
        } else if (isMaskCurrentlyVisible) {
            refreshVisibleMaskView()
        } else {
            removeCachedOverlayView()
        }
    }

    fun setManualVisible(visible: Boolean) {
        manualMaskRequested = visible
        if (!visible) {
            autoMaskRequested = false
        }
        reconcileVisibility(reason = "manual")
    }

    fun setAutoVisible(visible: Boolean, reason: String) {
        autoMaskRequested = visible
        reconcileVisibility(reason = reason)
    }

    private fun reconcileVisibility(reason: String) {
        val shouldShow = manualMaskRequested || autoMaskRequested
        val currentActivity = activity
        if (currentActivity == null) {
            if (!shouldShow) {
                isMaskCurrentlyVisible = false
            }
            return
        }
        currentActivity.runOnUiThread {
            val decorView = currentActivity.window?.decorView as? ViewGroup ?: return@runOnUiThread
            val contentView = decorView.findViewById<View>(android.R.id.content)
            val renderConfig = effectiveConfig

            if (shouldShow) {
                applyBlurEffect(contentView, renderConfig)
                var overlay = decorView.findViewWithTag<View>(MASK_VIEW_TAG)
                if (overlay == null) {
                    overlay = viewFactory.build(currentActivity, renderConfig, MASK_VIEW_TAG)
                    decorView.addView(
                        overlay,
                        FrameLayout.LayoutParams(
                            ViewGroup.LayoutParams.MATCH_PARENT,
                            ViewGroup.LayoutParams.MATCH_PARENT
                        )
                    )
                } else {
                    overlay.visibility = View.VISIBLE
                }
                overlay.bringToFront()
                if (!isMaskCurrentlyVisible) {
                    isMaskCurrentlyVisible = true
                    eventDispatcher.emitEvent(
                        ScreenProtectionEventTypeMessage.MASK_SHOWN,
                        mapOf("reason" to reason)
                    )
                }
            } else {
                clearBlurEffect(contentView)
                val overlay = decorView.findViewWithTag<View>(MASK_VIEW_TAG)
                if (overlay != null) {
                    overlay.visibility = View.GONE
                }
                if (isMaskCurrentlyVisible) {
                    isMaskCurrentlyVisible = false
                    eventDispatcher.emitEvent(
                        ScreenProtectionEventTypeMessage.MASK_HIDDEN,
                        mapOf("reason" to reason)
                    )
                }
            }
        }
    }

    private fun refreshVisibleMaskView() {
        val currentActivity = activity ?: return
        currentActivity.runOnUiThread {
            val decorView = currentActivity.window?.decorView as? ViewGroup ?: return@runOnUiThread
            val contentView = decorView.findViewById<View>(android.R.id.content)
            val existing = decorView.findViewWithTag<View>(MASK_VIEW_TAG)
            if (existing != null) {
                decorView.removeView(existing)
            }
            if (isMaskCurrentlyVisible) {
                val renderConfig = effectiveConfig
                applyBlurEffect(contentView, renderConfig)
                val rebuilt = viewFactory.build(currentActivity, renderConfig, MASK_VIEW_TAG)
                decorView.addView(
                    rebuilt,
                    FrameLayout.LayoutParams(
                        ViewGroup.LayoutParams.MATCH_PARENT,
                        ViewGroup.LayoutParams.MATCH_PARENT
                    )
                )
                rebuilt.bringToFront()
            }
        }
    }

    private fun removeCachedOverlayView() {
        val currentActivity = activity ?: return
        currentActivity.runOnUiThread {
            val decorView = currentActivity.window?.decorView as? ViewGroup ?: return@runOnUiThread
            val existing = decorView.findViewWithTag<View>(MASK_VIEW_TAG)
            if (existing != null) {
                decorView.removeView(existing)
            }
        }
    }

    private fun applyBlurEffect(contentView: View?, renderConfig: MaskOverlayConfig) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (renderConfig.style == ScreenProtectionMaskStyleMessage.BLUR && renderConfig.blurSigma > 0f) {
                contentView?.setRenderEffect(
                    RenderEffect.createBlurEffect(
                        renderConfig.blurSigma,
                        renderConfig.blurSigma,
                        Shader.TileMode.CLAMP
                    )
                )
            } else {
                contentView?.setRenderEffect(null)
            }
        }
    }

    private fun clearBlurEffect(contentView: View?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            contentView?.setRenderEffect(null)
        }
    }
}
