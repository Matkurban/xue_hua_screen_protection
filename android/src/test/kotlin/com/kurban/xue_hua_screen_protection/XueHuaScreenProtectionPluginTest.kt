package com.kurban.xue_hua_screen_protection

import com.kurban.xue_hua_screen_protection.config.MaskOverlayConfig
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertTrue

internal class XueHuaScreenProtectionPluginTest {

    @Test
    fun setSecureScreen_updatesAndQueriesState() {
        val plugin = XueHuaScreenProtectionPlugin()

        assertTrue(plugin.setSecureScreen(true))
        assertTrue(plugin.isSecureScreenEnabled())

        assertTrue(plugin.setSecureScreen(false))
        assertFalse(plugin.isSecureScreenEnabled())
    }

    @Test
    fun configureAppSwitcherProtection_updatesMaskStatus() {
        val plugin = XueHuaScreenProtectionPlugin()

        val enableConfig = ScreenProtectionMaskConfigMessage(
            enabled = true,
            style = ScreenProtectionMaskStyleMessage.BLUR,
            blurSigma = 20.0,
            backgroundColor = 0xEB0F172A,
            textColor = 0xFFFFFFFF,
            title = "Vault Locked",
            subtitle = "Hidden in switcher",
            showLockIcon = true,
            protectOnWindowBlur = true
        )
        assertTrue(plugin.configureAppSwitcherProtection(enableConfig))

        val enabledStatus = plugin.getProtectionStatus()
        assertFalse(enabledStatus.isSecureScreenEnabled)
        assertTrue(enabledStatus.isAppSwitcherMaskEnabled)
        assertFalse(enabledStatus.isScreenBeingRecorded)
        assertFalse(enabledStatus.isMaskCurrentlyVisible)
        assertEquals("android", enabledStatus.platform)

        val disableConfig = ScreenProtectionMaskConfigMessage(
            enabled = false,
            style = ScreenProtectionMaskStyleMessage.NONE,
            blurSigma = 0.0,
            backgroundColor = 0xEB0F172A,
            textColor = 0xFFFFFFFF,
            title = "",
            subtitle = "",
            showLockIcon = false,
            protectOnWindowBlur = false
        )
        assertTrue(plugin.configureAppSwitcherProtection(disableConfig))

        val disabledStatus = plugin.getProtectionStatus()
        assertFalse(disabledStatus.isSecureScreenEnabled)
        assertFalse(disabledStatus.isAppSwitcherMaskEnabled)
        assertFalse(disabledStatus.isScreenBeingRecorded)
        assertFalse(disabledStatus.isMaskCurrentlyVisible)
        assertEquals("android", disabledStatus.platform)
    }

    @Test
    fun getCapabilities_returnsAndroidCapabilities() {
        val plugin = XueHuaScreenProtectionPlugin()
        val capabilities = plugin.getCapabilities()

        assertEquals("android", capabilities.platform)
        assertTrue(capabilities.supportsHardwareAntiScreenshot)
        assertTrue(capabilities.supportsHardwareAntiRecording)
        assertTrue(capabilities.supportsScreenshotDetection)
        assertTrue(capabilities.supportsRecordingDetection)
        assertTrue(capabilities.supportsNativeAppSwitcherMask)
    }

    @Test
    fun showAndHidePrivacyMask_returnTrueWithoutFalseVisibilityWhenDetached() {
        val plugin = XueHuaScreenProtectionPlugin()

        assertTrue(plugin.showPrivacyMask())
        assertFalse(plugin.getProtectionStatus().isMaskCurrentlyVisible)
        assertTrue(plugin.hidePrivacyMask())
        assertFalse(plugin.getProtectionStatus().isMaskCurrentlyVisible)
    }

    @Test
    fun maskOverlayConfig_preservesEmptyTitleAndSubtitle() {
        val msg = ScreenProtectionMaskConfigMessage(
            enabled = true,
            style = ScreenProtectionMaskStyleMessage.BLUR,
            blurSigma = 16.0,
            backgroundColor = 0xEB0F172A,
            textColor = 0xFFFFFFFF,
            title = "",
            subtitle = "",
            showLockIcon = false,
            protectOnWindowBlur = true
        )
        val updated = MaskOverlayConfig().updatedFrom(msg)
        assertTrue(updated.isActive)
        assertEquals("", updated.title)
        assertEquals("", updated.subtitle)
    }
}
