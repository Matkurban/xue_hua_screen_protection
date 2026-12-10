package com.kurban.xue_hua_screen_protection.monitor

import android.content.ContentResolver
import android.database.ContentObserver
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.provider.MediaStore

private val SCREENSHOT_KEYWORDS = listOf(
    "screenshot",
    "screen_shot",
    "screencapture",
    "screen_capture",
    "截屏",
    "截图"
)

internal class MediaStoreScreenshotObserver(
    handler: Handler,
    private val contentResolver: ContentResolver,
    private val onScreenshotDetected: (String) -> Unit
) : ContentObserver(handler) {

    override fun onChange(selfChange: Boolean, uri: Uri?) {
        super.onChange(selfChange, uri)
        if (uri == null) return
        val uriText = uri.toString().lowercase()
        if (!uriText.contains("images")) return
        if (isScreenshotUri(uri)) {
            onScreenshotDetected("MediaStoreContentObserver")
        }
    }

    private fun isScreenshotUri(uri: Uri): Boolean {
        val projection = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            arrayOf(
                MediaStore.Images.Media.DISPLAY_NAME,
                MediaStore.Images.Media.RELATIVE_PATH
            )
        } else {
            @Suppress("DEPRECATION")
            arrayOf(
                MediaStore.Images.Media.DISPLAY_NAME,
                MediaStore.Images.Media.DATA
            )
        }

        return try {
            contentResolver.query(uri, projection, null, null, null)?.use { cursor ->
                if (!cursor.moveToFirst()) return false
                val nameIndex = cursor.getColumnIndex(MediaStore.Images.Media.DISPLAY_NAME)
                val pathColumn = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    MediaStore.Images.Media.RELATIVE_PATH
                } else {
                    @Suppress("DEPRECATION")
                    MediaStore.Images.Media.DATA
                }
                val pathIndex = cursor.getColumnIndex(pathColumn)
                val displayName = if (nameIndex >= 0) cursor.getString(nameIndex).orEmpty().lowercase() else ""
                val path = if (pathIndex >= 0) cursor.getString(pathIndex).orEmpty().lowercase() else ""
                SCREENSHOT_KEYWORDS.any { keyword ->
                    displayName.contains(keyword) || path.contains(keyword)
                }
            } ?: false
        } catch (_: Throwable) {
            false
        }
    }
}
