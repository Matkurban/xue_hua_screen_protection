import Cocoa
import FlutterMacOS
import XCTest

@testable import xue_hua_screen_protection

class RunnerTests: XCTestCase {

  func testSetAndQuerySecureScreen() throws {
    let plugin = XueHuaScreenProtectionPlugin()

    XCTAssertTrue(try plugin.setSecureScreen(enabled: true))
    XCTAssertTrue(try plugin.isSecureScreenEnabled())

    XCTAssertTrue(try plugin.setSecureScreen(enabled: false))
    XCTAssertFalse(try plugin.isSecureScreenEnabled())
  }

  func testGetCapabilitiesReturnsMacOS() throws {
    let plugin = XueHuaScreenProtectionPlugin()
    let capabilities = try plugin.getCapabilities()

    XCTAssertEqual(capabilities.platform, "macos")
    XCTAssertTrue(capabilities.supportsHardwareAntiScreenshot)
    XCTAssertTrue(capabilities.supportsHardwareAntiRecording)
    XCTAssertTrue(capabilities.supportsScreenshotDetection)
    XCTAssertTrue(capabilities.supportsRecordingDetection)
    XCTAssertTrue(capabilities.supportsNativeAppSwitcherMask)
    XCTAssertTrue(capabilities.supportsNativeBlurEffect)
  }

  func testConfigureAppSwitcherProtectionUpdatesStatus() throws {
    let plugin = XueHuaScreenProtectionPlugin()

    let enableConfig = ScreenProtectionMaskConfigMessage(
      enabled: true,
      style: .blur,
      blurSigma: 20.0,
      backgroundColor: 0xEB0F172A,
      textColor: 0xFFFFFFFF,
      title: "Vault Locked",
      subtitle: "Hidden",
      showLockIcon: true,
      protectOnWindowBlur: true
    )
    XCTAssertTrue(try plugin.configureAppSwitcherProtection(config: enableConfig))
    let enabledStatus = try plugin.getProtectionStatus()
    XCTAssertTrue(enabledStatus.isAppSwitcherMaskEnabled)
    XCTAssertEqual(enabledStatus.platform, "macos")

    let disableConfig = ScreenProtectionMaskConfigMessage(
      enabled: false,
      style: .none,
      blurSigma: 0.0,
      backgroundColor: 0xEB0F172A,
      textColor: 0xFFFFFFFF,
      title: "",
      subtitle: "",
      showLockIcon: false,
      protectOnWindowBlur: false
    )
    XCTAssertTrue(try plugin.configureAppSwitcherProtection(config: disableConfig))
    let disabledStatus = try plugin.getProtectionStatus()
    XCTAssertFalse(disabledStatus.isAppSwitcherMaskEnabled)

    let emptyTitleConfig = ScreenProtectionMaskConfigMessage(
      enabled: true,
      style: .blur,
      blurSigma: 20.0,
      backgroundColor: 0xEB0F172A,
      textColor: 0xFFFFFFFF,
      title: "",
      subtitle: "",
      showLockIcon: false,
      protectOnWindowBlur: true
    )
    let mapped = MaskOverlayConfig.from(message: emptyTitleConfig)
    XCTAssertEqual(mapped.title, "")
    XCTAssertEqual(mapped.subtitle, "")
  }
}
