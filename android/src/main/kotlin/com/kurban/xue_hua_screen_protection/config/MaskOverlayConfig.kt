package com.kurban.xue_hua_screen_protection.config

import android.graphics.Color
import com.kurban.xue_hua_screen_protection.ScreenProtectionMaskConfigMessage
import com.kurban.xue_hua_screen_protection.ScreenProtectionMaskStyleMessage

internal data class MaskOverlayConfig(
    val enabled: Boolean = false,
    val style: ScreenProtectionMaskStyleMessage = ScreenProtectionMaskStyleMessage.BLUR,
    val blurSigma: Float = 20.0f,
    val backgroundColor: Int = 0xEB0F172A.toInt(),
    val textColor: Int = Color.WHITE,
    val title: String = "Privacy Protected",
    val subtitle: String = "Screen content is hidden to protect sensitive information.",
    val showLockIcon: Boolean = true,
    val protectOnWindowBlur: Boolean = true
) {
    val isActive: Boolean
        get() = enabled && style != ScreenProtectionMaskStyleMessage.NONE

    fun updatedFrom(message: ScreenProtectionMaskConfigMessage): MaskOverlayConfig {
        return MaskOverlayConfig(
            enabled = message.enabled,
            style = message.style,
            blurSigma = message.blurSigma.toFloat().coerceIn(0.0f, 50.0f),
            backgroundColor = message.backgroundColor.toInt(),
            textColor = message.textColor.toInt(),
            title = message.title.ifEmpty { "Privacy Protected" },
            subtitle = message.subtitle,
            showLockIcon = message.showLockIcon,
            protectOnWindowBlur = message.protectOnWindowBlur
        )
    }
}
