import Flutter
import UIKit

/// Registers the package's native views. Flutter calls this itself
/// (GeneratedPluginRegistrant), so apps add nothing to AppDelegate.
///
/// - `clixade_glass_tab_bar`: a UITabBar (GlassTabBar on the Dart side)
/// - `clixade_glass_effect`: a glass shape (GlassContainer / GlassButton)
public class ClixadeLiquidGlassPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    registrar.register(
      GlassTabBarFactory(messenger: registrar.messenger()),
      withId: "clixade_glass_tab_bar"
    )
    registrar.register(GlassEffectFactory(), withId: "clixade_glass_effect")
  }
}

// MARK: - Shared params

/// Parameters every view reads the same way.
private struct GlassParams {
  let raw: [String: Any]

  init(_ args: Any?) { raw = args as? [String: Any] ?? [:] }

  func color(_ key: String, alphaKey: String? = nil) -> UIColor? {
    guard let hex = raw[key] as? String, let color = UIColor(glassHex: hex) else { return nil }
    if let alphaKey, let alpha = raw[alphaKey] as? Double {
      return color.withAlphaComponent(CGFloat(alpha))
    }
    return color
  }

  /// "light" (default), "dark" or "system". Light by default: left to the
  /// system, a light-only app on a dark-mode phone gets dark glass.
  var interfaceStyle: UIUserInterfaceStyle {
    switch raw["brightness"] as? String {
    case "dark": return .dark
    case "system": return .unspecified
    default: return .light
    }
  }
}

// MARK: - Tab bar

/// Builds a `GlassTabBarView` for each `GlassTabBar` widget.
class GlassTabBarFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
    super.init()
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    GlassTabBarView(frame: frame, viewId: viewId, args: args, messenger: messenger)
  }
}

/// A UITabBar driven from Flutter. Built against the iOS 26 SDK it draws the
/// system's Liquid Glass.
///
/// Params: `items` ([{title, icon, selectedIcon}], SF Symbol names),
/// `selectedIndex`, `tintColor`, `unselectedTintColor` ("#RRGGBB"),
/// `brightness`.
/// Channel `clixade_glass_tab_bar_<id>`: sends `onTap(index)`, takes
/// `select(index)`.
class GlassTabBarView: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let tabBar: UITabBar
  private let channel: FlutterMethodChannel

  init(frame: CGRect, viewId: Int64, args: Any?, messenger: FlutterBinaryMessenger) {
    tabBar = UITabBar(frame: frame)
    channel = FlutterMethodChannel(
      name: "clixade_glass_tab_bar_\(viewId)",
      binaryMessenger: messenger
    )
    super.init()

    let params = GlassParams(args)
    let items = params.raw["items"] as? [[String: String]] ?? []
    let unselected = params.color("unselectedTintColor")
    tabBar.items = items.enumerated().map { index, item in
      var image = UIImage(systemName: item["icon"] ?? "circle")
      // iOS 26's Liquid Glass tab bar ignores `unselectedItemTintColor` and
      // draws unselected icons in its own dark label colour. An icon that is
      // already coloured (.alwaysOriginal) is left as it is, so the colour
      // sticks. The selected image stays a template, so `tintColor` still
      // colours it.
      if let color = unselected {
        image = image?.withTintColor(color, renderingMode: .alwaysOriginal)
      }
      let tabItem = UITabBarItem(
        title: item["title"],
        image: image,
        selectedImage: UIImage(systemName: item["selectedIcon"] ?? item["icon"] ?? "circle")
      )
      if let color = unselected {
        tabItem.setTitleTextAttributes([.foregroundColor: color], for: .normal)
      }
      tabItem.tag = index
      return tabItem
    }

    if let color = params.color("tintColor") { tabBar.tintColor = color }
    if let color = unselected {
      // Still honoured before iOS 26.
      tabBar.unselectedItemTintColor = color
      // iOS 26 takes the unselected label colour only from the appearance.
      let appearance = UITabBarAppearance()
      appearance.configureWithDefaultBackground()
      for layout in [
        appearance.stackedLayoutAppearance,
        appearance.inlineLayoutAppearance,
        appearance.compactInlineLayoutAppearance,
      ] {
        layout.normal.iconColor = color
        layout.normal.titleTextAttributes = [.foregroundColor: color]
        if let tint = params.color("tintColor") {
          layout.selected.iconColor = tint
          layout.selected.titleTextAttributes = [.foregroundColor: tint]
        }
      }
      tabBar.standardAppearance = appearance
      tabBar.scrollEdgeAppearance = appearance
    }
    tabBar.overrideUserInterfaceStyle = params.interfaceStyle

    select(params.raw["selectedIndex"] as? Int ?? 0)
    tabBar.delegate = self

    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "select", let index = call.arguments as? Int {
        self?.select(index)
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView { tabBar }

  private func select(_ index: Int) {
    guard let items = tabBar.items, items.indices.contains(index) else { return }
    tabBar.selectedItem = items[index]
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    channel.invokeMethod("onTap", arguments: item.tag)
  }
}

// MARK: - Glass shape

/// Builds a `GlassEffectView` for each `GlassContainer` / `GlassButton`.
class GlassEffectFactory: NSObject, FlutterPlatformViewFactory {
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect,
    viewIdentifier viewId: Int64,
    arguments args: Any?
  ) -> FlutterPlatformView {
    GlassEffectView(frame: frame, args: args)
  }
}

/// Just the glass: the Flutter widget draws its content on top.
///
/// Params: `style` ("regular" | "clear"), `tintColor` ("#RRGGBB") with
/// `tintAlpha` (0…1), `interactive` (Bool), `shape` ("rectangle" | "capsule"
/// | "circle"), `cornerRadius` (for rectangle), `brightness`.
class GlassEffectView: NSObject, FlutterPlatformView {
  private let host: GlassShapeView

  init(frame: CGRect, args: Any?) {
    let params = GlassParams(args)
    host = GlassShapeView(
      frame: frame,
      shape: params.raw["shape"] as? String ?? "rectangle",
      cornerRadius: CGFloat(params.raw["cornerRadius"] as? Double ?? 0)
    )
    super.init()

    host.overrideUserInterfaceStyle = params.interfaceStyle
    host.install(effectView: Self.makeEffectView(params))
  }

  func view() -> UIView { host }

  private static func makeEffectView(_ params: GlassParams) -> UIVisualEffectView {
    // Compiled only by Xcode 26+ (Swift 6.2), which has the glass APIs. Older
    // Xcode still builds the package, and every iOS gets the blur below.
    #if compiler(>=6.2)
    if #available(iOS 26.0, *) {
      let effect = UIGlassEffect(style: params.raw["style"] as? String == "clear" ? .clear : .regular)
      effect.tintColor = params.color("tintColor", alphaKey: "tintAlpha")
      effect.isInteractive = params.raw["interactive"] as? Bool ?? false
      return UIVisualEffectView(effect: effect)
    }
    #endif
    return UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))
  }
}

/// Holds the effect view and keeps its corners right as Flutter resizes it.
private class GlassShapeView: UIView {
  private let shape: String
  private let cornerRadius: CGFloat
  private var effectView: UIVisualEffectView?

  init(frame: CGRect, shape: String, cornerRadius: CGFloat) {
    self.shape = shape
    self.cornerRadius = cornerRadius
    super.init(frame: frame)
    backgroundColor = .clear
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

  func install(effectView: UIVisualEffectView) {
    effectView.frame = bounds
    effectView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    effectView.clipsToBounds = true
    addSubview(effectView)
    self.effectView = effectView
    setNeedsLayout()
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard let effectView else { return }

    // Capsule and circle follow the current size, which Flutter can change.
    let radius: CGFloat
    switch shape {
    case "capsule", "circle": radius = min(bounds.width, bounds.height) / 2
    default: radius = cornerRadius
    }

    #if compiler(>=6.2)
    if #available(iOS 26.0, *) {
      effectView.cornerConfiguration = shape == "rectangle"
        ? .corners(radius: .fixed(Double(radius)))
        : .capsule()
      return
    }
    #endif
    effectView.layer.cornerCurve = .continuous
    effectView.layer.cornerRadius = radius
  }
}

// MARK: - Helpers

private extension UIColor {
  /// "#RRGGBB" or "RRGGBB"; nil for anything else.
  convenience init?(glassHex hex: String) {
    var value = hex.trimmingCharacters(in: .whitespaces)
    if value.hasPrefix("#") { value.removeFirst() }
    guard value.count == 6, let rgb = UInt32(value, radix: 16) else { return nil }
    self.init(
      red: CGFloat((rgb >> 16) & 0xFF) / 255,
      green: CGFloat((rgb >> 8) & 0xFF) / 255,
      blue: CGFloat(rgb & 0xFF) / 255,
      alpha: 1
    )
  }
}
