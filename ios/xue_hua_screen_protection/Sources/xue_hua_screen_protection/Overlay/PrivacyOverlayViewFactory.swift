import UIKit

final class PrivacyOverlayViewFactory {
  func build(frame: CGRect, config: MaskOverlayConfig) -> UIView {
    let container = UIView(frame: frame)
    container.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    container.isUserInteractionEnabled = true

    if config.style == .blur {
      let blurEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
      let blurView = UIVisualEffectView(effect: blurEffect)
      blurView.frame = container.bounds
      blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      container.addSubview(blurView)

      let tintOverlay = UIView(frame: container.bounds)
      tintOverlay.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      tintOverlay.backgroundColor = config.backgroundColor.withAlphaComponent(0.65)
      container.addSubview(tintOverlay)
    } else {
      container.backgroundColor = config.backgroundColor
    }

    let stack = UIStackView()
    stack.axis = .vertical
    stack.alignment = .center
    stack.spacing = 12
    stack.translatesAutoresizingMaskIntoConstraints = false

    if config.showLockIcon {
      let iconConfig = UIImage.SymbolConfiguration(pointSize: 40, weight: .semibold)
      let iconImage = UIImage(systemName: "lock.shield.fill", withConfiguration: iconConfig)
      let imageView = UIImageView(image: iconImage)
      imageView.tintColor = config.textColor
      stack.addArrangedSubview(imageView)
    }

    if !config.title.isEmpty {
      let titleLabel = UILabel()
      titleLabel.text = config.title
      titleLabel.textColor = config.textColor
      titleLabel.font = UIFont.systemFont(ofSize: 20, weight: .bold)
      titleLabel.textAlignment = .center
      titleLabel.numberOfLines = 0
      stack.addArrangedSubview(titleLabel)
    }

    if !config.subtitle.isEmpty {
      let subtitleLabel = UILabel()
      subtitleLabel.text = config.subtitle
      subtitleLabel.textColor = config.textColor.withAlphaComponent(0.82)
      subtitleLabel.font = UIFont.systemFont(ofSize: 14, weight: .regular)
      subtitleLabel.textAlignment = .center
      subtitleLabel.numberOfLines = 0
      stack.addArrangedSubview(subtitleLabel)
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
