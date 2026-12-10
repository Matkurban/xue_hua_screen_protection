package com.kurban.xue_hua_screen_protection.monitor

import android.app.Activity
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore

internal class ScreenshotMonitor(
    private val eventDispatcher: CaptureEventDispatcher
) {
    private val mainHandler: Handler by lazy(LazyThreadSafetyMode.NONE) {
        Handler(Looper.getMainLooper())
    }
    private var applicationContext: Context? = null
    private var mediaStoreObserver: MediaStoreScreenshotObserver? = null
    private var screenCaptureCallbackObj: Any? = null

    fun start(context: Context) {
        applicationContext = context
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            registerMediaStoreObserver()
        }
    }

    fun stop() {
        unregisterMediaStoreObserver()
        applicationContext = null
    }

    fun attachActivity(targetActivity: Activity) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            try {
                val callback = Activity.ScreenCaptureCallback {
                    eventDispatcher.emitScreenshotDetected("ScreenCaptureCallback_API34")
                }
                targetActivity.registerScreenCaptureCallback(targetActivity.mainExecutor, callback)
                screenCaptureCallbackObj = callback
                unregisterMediaStoreObserver()
                return
            } catch (_: Throwable) {
                // Host app might not have DETECT_SCREEN_CAPTURE or OEM restricted it.
                registerMediaStoreObserver()
            }
        } else {
            registerMediaStoreObserver()
        }
    }

    fun detachActivity(targetActivity: Activity) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val callback = screenCaptureCallbackObj as? Activity.ScreenCaptureCallback ?: return
            try {
                targetActivity.unregisterScreenCaptureCallback(callback)
            } catch (_: Throwable) {
            } finally {
                screenCaptureCallbackObj = null
            }
        }
    }

    private fun registerMediaStoreObserver() {
        val resolver = applicationContext?.contentResolver ?: return
        if (mediaStoreObserver != null) return

        val observer = MediaStoreScreenshotObserver(
            handler = mainHandler,
            contentResolver = resolver,
            onScreenshotDetected = { source ->
                eventDispatcher.emitScreenshotDetected(source)
            }
        )
        try {
            resolver.registerContentObserver(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                true,
                observer
            )
            mediaStoreObserver = observer
        } catch (_: Throwable) {
        }
    }

    private fun unregisterMediaStoreObserver() {
        val resolver = applicationContext?.contentResolver ?: return
        val observer = mediaStoreObserver ?: return
        try {
            resolver.unregisterContentObserver(observer)
        } catch (_: Throwable) {
        } finally {
            mediaStoreObserver = null
        }
    }
}
