import Cocoa

final class PrivacyOverlayViewFactory {
    func build(frame: NSRect, config: MaskOverlayConfig) -> NSView {
        let container = NSView(frame: frame)
        container.autoresizingMask = [.width, .height]
        container.wantsLayer = true

        if config.style == .blur {
            let visualEffect = NSVisualEffectView(frame: container.bounds)
            visualEffect.autoresizingMask = [.width, .height]
            visualEffect.blendingMode = .withinWindow
            visualEffect.material = .hudWindow
            visualEffect.state = .active
            container.addSubview(visualEffect)

            let tintView = NSView(frame: container.bounds)
            tintView.autoresizingMask = [.width, .height]
            tintView.wantsLayer = true
            tintView.layer?.backgroundColor = config.backgroundColor.withAlphaComponent(0.68).cgColor
            container.addSubview(tintView)
        } else {
            container.layer?.backgroundColor = config.backgroundColor.cgColor
        }

        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false

        if config.showLockIcon {
            if let symbolImage = NSImage(
                systemSymbolName: "lock.shield.fill",
                accessibilityDescription: "Privacy Protected"
            ) {
                let symbolConfig = NSImage.SymbolConfiguration(pointSize: 40, weight: .semibold)
                let configuredImage = symbolImage.withSymbolConfiguration(symbolConfig) ?? symbolImage
                let imageView = NSImageView(image: configuredImage)
                imageView.contentTintColor = config.textColor
                stack.addArrangedSubview(imageView)
            }
        }

        if !config.title.isEmpty {
            let titleField = NSTextField(labelWithString: config.title)
            titleField.font = NSFont.systemFont(ofSize: 20, weight: .bold)
            titleField.textColor = config.textColor
            titleField.alignment = .center
            titleField.maximumNumberOfLines = 2
            stack.addArrangedSubview(titleField)
        }

        if !config.subtitle.isEmpty {
            let subField = NSTextField(wrappingLabelWithString: config.subtitle)
            subField.font = NSFont.systemFont(ofSize: 14, weight: .regular)
            subField.textColor = config.textColor.withAlphaComponent(0.82)
            subField.alignment = .center
            subField.preferredMaxLayoutWidth = 420
            stack.addArrangedSubview(subField)
        }

        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: container.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -32),
        ])

        return container
    }
}
