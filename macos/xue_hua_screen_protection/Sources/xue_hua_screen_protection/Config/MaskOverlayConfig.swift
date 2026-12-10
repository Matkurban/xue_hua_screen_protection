import Cocoa

struct MaskOverlayConfig {
    var enabled: Bool = false
    var style: ScreenProtectionMaskStyleMessage = .blur
    var blurSigma: Double = 20.0
    var backgroundColor: NSColor = .init(
        srgbRed: 15.0 / 255.0,
        green: 23.0 / 255.0,
        blue: 42.0 / 255.0,
        alpha: 0.92
    )
    var textColor: NSColor = .white
    var title: String = "Privacy Protected"
    var subtitle: String = "Screen content is hidden to protect sensitive information."
    var showLockIcon: Bool = true
    var protectOnWindowBlur: Bool = true

    var isActive: Bool {
        return enabled && style != .none
    }

    static func from(message: ScreenProtectionMaskConfigMessage) -> MaskOverlayConfig {
        return MaskOverlayConfig(
            enabled: message.enabled,
            style: message.style,
            blurSigma: message.blurSigma,
            backgroundColor: colorFromARGB(message.backgroundColor),
            textColor: colorFromARGB(message.textColor),
            title: message.title.isEmpty ? "Privacy Protected" : message.title,
            subtitle: message.subtitle,
            showLockIcon: message.showLockIcon,
            protectOnWindowBlur: message.protectOnWindowBlur
        )
    }

    static func colorFromARGB(_ argb: Int64) -> NSColor {
        let a = CGFloat((argb >> 24) & 0xFF) / 255.0
        let r = CGFloat((argb >> 16) & 0xFF) / 255.0
        let g = CGFloat((argb >> 8) & 0xFF) / 255.0
        let b = CGFloat(argb & 0xFF) / 255.0
        return NSColor(srgbRed: r, green: g, blue: b, alpha: a)
    }
}
