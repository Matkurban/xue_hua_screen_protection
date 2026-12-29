import Flutter
import UIKit
import XCTest

@testable import xue_hua_screen_protection

class RunnerTests: XCTestCase {

  func testSetAndQuerySecureScreen() throws {
    let plugin = XueHuaScreenProtectionPlugin()

    XCTAssertTrue(try plugin.setSecureScreen(enabled: true))
    XCTAssertTrue(try plugin.isSecureScreenEnabled())

    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let window: UIWindow? = {
      if let sceneWindow = scenes.flatMap(\.windows).first(where: { !$0.isHidden }) {
        return sceneWindow
      }
      if scenes.isEmpty && !UIApplication.shared.supportsMultipleScenes {
        return UIApplication.shared.delegate?.window ?? nil
      }
      return nil
    }()
    if let window = window {
      let winMaskEnabled = (window.layer.value(forKey: "disableUpdateMask") as? NSNumber)?.intValue ?? 0
      XCTAssertNotEqual(winMaskEnabled, 0, "window.layer disableUpdateMask should be set when enabled")
    }

    XCTAssertTrue(try plugin.setSecureScreen(enabled: false))
    XCTAssertFalse(try plugin.isSecureScreenEnabled())

    if let window = window {
      let winMaskDisabled = (window.layer.value(forKey: "disableUpdateMask") as? NSNumber)?.intValue ?? -1
      let rootMaskDisabled = (window.rootViewController?.view.layer.value(forKey: "disableUpdateMask") as? NSNumber)?.intValue ?? -1
      let superlayerMaskDisabled = (window.layer.superlayer?.value(forKey: "disableUpdateMask") as? NSNumber)?.intValue ?? -1
      XCTAssertEqual(winMaskDisabled, 0, "window.layer disableUpdateMask must be cleared on disable")
      XCTAssertEqual(rootMaskDisabled, 0, "rootViewController.view.layer disableUpdateMask must be cleared on disable")
      XCTAssertEqual(superlayerMaskDisabled, 0, "window.layer.superlayer disableUpdateMask must be cleared on disable")
    }
  }

  func testGetCapabilitiesReturnsIOS() throws {
    let plugin = XueHuaScreenProtectionPlugin()
    let capabilities = try plugin.getCapabilities()

    XCTAssertEqual(capabilities.platform, "ios")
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
    XCTAssertEqual(enabledStatus.platform, "ios")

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
