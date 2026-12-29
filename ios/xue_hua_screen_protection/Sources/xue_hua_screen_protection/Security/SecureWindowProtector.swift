import Flutter
import UIKit

final class SecureWindowProtector {
  private var secureScreenEnabledState: Bool = false
  private var windowSecureFields: [ObjectIdentifier: UITextField] = [:]

  var isSecureScreenEnabled: Bool {
    return secureScreenEnabledState
  }

  func targetWindows() -> [UIWindow] {
    var windows: [UIWindow] = []
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    for scene in scenes {
      for window in scene.windows where !window.isHidden {
        if !windows.contains(where: { $0 === window }) {
          windows.append(window)
        }
      }
    }
    if scenes.isEmpty, !UIApplication.shared.supportsMultipleScenes,
       let delegateWindow = UIApplication.shared.delegate?.window ?? nil {
      if !windows.contains(where: { $0 === delegateWindow }) {
        windows.append(delegateWindow)
      }
    }
    return windows
  }

  func isAnyScreenCaptured() -> Bool {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    if !scenes.isEmpty {
      return scenes.contains { $0.screen.isCaptured }
    }
    if let windowScreen = activeKeyWindow()?.windowScene?.screen {
      return windowScreen.isCaptured
    }
    if #unavailable(iOS 16.0) {
      return UIScreen.main.isCaptured
    }
    return false
  }

  func activeKeyWindow() -> UIWindow? {
    let windows = targetWindows()
    if let keyWindow = windows.first(where: { $0.isKeyWindow }) {
      return keyWindow
    }
    if let flutterWindow = windows.first(where: { $0.rootViewController is FlutterViewController }) {
      return flutterWindow
    }
    return windows.first
  }

  func setSecureScreen(enabled: Bool) {
    secureScreenEnabledState = enabled
    if Thread.isMainThread {
      applySecureScreen(enabled: secureScreenEnabledState)
    } else {
      DispatchQueue.main.async { [weak self] in
        guard let self = self else { return }
        self.applySecureScreen(enabled: self.secureScreenEnabledState)
      }
    }
  }

  func reapplyIfEnabled() {
    guard secureScreenEnabledState else { return }
    applySecureScreen(enabled: true)
  }

  func pruneStaleWindows() {
    let activeKeys = Set(targetWindows().map { ObjectIdentifier($0) })
    let staleKeys = windowSecureFields.keys.filter { !activeKeys.contains($0) }
    for key in staleKeys {
      windowSecureFields.removeValue(forKey: key)
    }
  }

  private func applySecureScreen(enabled: Bool) {
    secureScreenEnabledState = enabled
    pruneStaleWindows()
    let windows = targetWindows()
    guard !windows.isEmpty else {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) { [weak self] in
        guard let self = self, self.secureScreenEnabledState == enabled else { return }
        if !self.targetWindows().isEmpty {
          self.applySecureScreen(enabled: enabled)
        }
      }
      return
    }

    for window in windows {
      ensureWindowLayerHostedInSecureField(window, enabled: enabled)
      applyKvcSecureFlag(to: window.layer, enabled: enabled)
      if let rootLayer = window.rootViewController?.view.layer {
        applyKvcSecureFlag(to: rootLayer, enabled: enabled)
      }
    }
  }

  private func ensureWindowLayerHostedInSecureField(_ window: UIWindow, enabled: Bool) {
    let key = ObjectIdentifier(window)
    if let existingField = windowSecureFields[key] {
      existingField.isSecureTextEntry = enabled
      return
    }

    guard enabled else { return }

    guard let windowSuperlayer = window.layer.superlayer else {
      DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak self, weak window] in
        guard let self = self, let window = window else { return }
        self.ensureWindowLayerHostedInSecureField(window, enabled: self.secureScreenEnabledState)
      }
      return
    }

    let field = UITextField()
    let leftView = UIView(
      frame: CGRect(x: 0, y: 0, width: field.frame.width, height: field.frame.height)
    )
    field.backgroundColor = .clear
    field.isUserInteractionEnabled = false
    field.isSecureTextEntry = true
    field.semanticContentAttribute = .forceLeftToRight
    field.leftView = leftView
    field.leftViewMode = .always

    window.addSubview(field)
    field.setNeedsLayout()
    field.layoutIfNeeded()

    windowSuperlayer.addSublayer(field.layer)

    let secureSublayer: CALayer? = {
      if let canvasSubview = field.subviews.first(where: {
        let name = NSStringFromClass(type(of: $0))
        return name.contains("TextLayoutCanvasView") || name.contains("CanvasView")
      }) {
        return canvasSubview.layer
      }
      return field.layer.sublayers?.last ?? field.layer.sublayers?.first
    }()

    secureSublayer?.addSublayer(window.layer)
    field.isSecureTextEntry = enabled
    windowSecureFields[key] = field
  }

  private func applyKvcSecureFlag(to layer: CALayer, enabled: Bool) {
    let textField = UITextField()
    textField.isSecureTextEntry = !enabled
    let canvasView = textField.subviews.first(where: {
      let name = NSStringFromClass(type(of: $0))
      return name.contains("TextLayoutCanvasView") || name.contains("CanvasView")
    }) ?? textField.subviews.first

    guard let secureView = canvasView else { return }
    let previousLayer = secureView.layer
    secureView.setValue(layer, forKey: "layer")
    textField.isSecureTextEntry = enabled
    secureView.setValue(previousLayer, forKey: "layer")
  }
}
