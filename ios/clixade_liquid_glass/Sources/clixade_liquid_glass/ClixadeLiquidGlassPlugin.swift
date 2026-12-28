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
      GlassTabBarFactory(registrar: registrar),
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
    if let alpha = raw[alphaKey ?? key + "Alpha"] as? Double {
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
  private let registrar: FlutterPluginRegistrar

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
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
    GlassTabBarView(frame: frame, viewId: viewId, args: args, registrar: registrar)
  }
}

/// A UITabBar driven from Flutter. Built against the iOS 26 SDK it draws the
/// system's Liquid Glass.
///
/// Params (colours are "#RRGGBB" plus an optional "<key>Alpha"):
/// - `items`: [{title, icon, selectedIcon (SF Symbols), iconAsset,
///   selectedIconAsset (Flutter asset paths), keepIconColors, color, badge,
///   badgeColor}]
/// - `selectedIndex`, `brightness`
/// - `selectedIconColor`, `unselectedIconColor`, `selectedLabelColor`,
///   `unselectedLabelColor`, `badgeColor`, `glassTintColor`
/// - `labelFontSize`, `labelFontWeight` (100–900), `assetIconSize`
///
/// Channel `clixade_glass_tab_bar_<id>`: sends `onTap(index)`, takes
/// `select(index)` and `update(params)`.
class GlassTabBarView: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let tabBar: UITabBar
  private let channel: FlutterMethodChannel
  private let registrar: FlutterPluginRegistrar

  init(frame: CGRect, viewId: Int64, args: Any?, registrar: FlutterPluginRegistrar) {
    tabBar = UITabBar(frame: frame)
    self.registrar = registrar
    channel = FlutterMethodChannel(
      name: "clixade_glass_tab_bar_\(viewId)",
      binaryMessenger: registrar.messenger()
    )
    super.init()

    configure(GlassParams(args))
    tabBar.delegate = self

    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "select":
        if let index = call.arguments as? Int { self?.select(index) }
        result(nil)
      case "update":
        self?.configure(GlassParams(call.arguments))
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  func view() -> UIView { tabBar }

  /// Applies every param. Runs at creation and on each `update`.
  ///
  /// iOS 26's Liquid Glass bar ignores `unselectedItemTintColor` and parts of
  /// the appearance API, so each colour is set three ways: baked into the
  /// icon image (.alwaysOriginal, which the system leaves alone), on the item,
  /// and in a UITabBarAppearance (what earlier iOS versions read).
  private func configure(_ params: GlassParams) {
    let selectedIcon = params.color("selectedIconColor")
    let unselectedIcon = params.color("unselectedIconColor")
    let selectedLabel = params.color("selectedLabelColor")
    let unselectedLabel = params.color("unselectedLabelColor")
    let badgeColor = params.color("badgeColor")
    let font = Self.font(params)
    let iconSize = CGFloat(params.raw["assetIconSize"] as? Double ?? 25)

    let items = params.raw["items"] as? [[String: Any]] ?? []
    tabBar.items = items.enumerated().map { index, item in
      let itemParams = GlassParams(item)
      // A tab's own colour wins over the bar's selected colours.
      let tabColor = itemParams.color("color")
      let onIcon = tabColor ?? selectedIcon
      let onLabel = tabColor ?? selectedLabel
      let keepColors = item["keepIconColors"] as? Bool ?? false

      let normal = image(item, asset: "iconAsset", symbol: "icon", size: iconSize)
      let selected = image(item, asset: "selectedIconAsset", symbol: "selectedIcon", size: iconSize)
        ?? normal
      let tabItem = UITabBarItem(
        title: item["title"] as? String,
        image: Self.colored(normal, unselectedIcon, keep: keepColors),
        selectedImage: Self.colored(selected, onIcon, keep: keepColors)
      )
      tabItem.tag = index
      tabItem.setTitleTextAttributes(Self.attributes(unselectedLabel, font), for: .normal)
      tabItem.setTitleTextAttributes(Self.attributes(onLabel, font), for: .selected)

      if let badge = item["badge"] as? String {
        tabItem.badgeValue = badge
        tabItem.badgeColor = itemParams.color("badgeColor") ?? badgeColor
      }

      // Per-tab appearance: iOS 26 reads a tab's own label colours from here.
      let appearance = makeAppearance(
        params,
        selectedIcon: onIcon, unselectedIcon: unselectedIcon,
        selectedLabel: onLabel, unselectedLabel: unselectedLabel,
        badge: itemParams.color("badgeColor") ?? badgeColor, font: font
      )
      tabItem.standardAppearance = appearance
      tabItem.scrollEdgeAppearance = appearance
      return tabItem
    }

    if let color = selectedIcon { tabBar.tintColor = color }
    if let color = unselectedIcon { tabBar.unselectedItemTintColor = color }
    let appearance = makeAppearance(
      params,
      selectedIcon: selectedIcon, unselectedIcon: unselectedIcon,
      selectedLabel: selectedLabel, unselectedLabel: unselectedLabel,
      badge: badgeColor, font: font
    )
    tabBar.standardAppearance = appearance
    tabBar.scrollEdgeAppearance = appearance
    tabBar.overrideUserInterfaceStyle = params.interfaceStyle

    select(params.raw["selectedIndex"] as? Int ?? 0)
  }

  private func makeAppearance(
    _ params: GlassParams,
    selectedIcon: UIColor?, unselectedIcon: UIColor?,
    selectedLabel: UIColor?, unselectedLabel: UIColor?,
    badge: UIColor?, font: UIFont?
  ) -> UITabBarAppearance {
    let appearance = UITabBarAppearance()
    appearance.configureWithDefaultBackground()
    if let tint = params.color("glassTintColor") {
      appearance.backgroundColor = tint
    }
    for layout in [
      appearance.stackedLayoutAppearance,
      appearance.inlineLayoutAppearance,
      appearance.compactInlineLayoutAppearance,
    ] {
      if let color = unselectedIcon { layout.normal.iconColor = color }
      if let color = selectedIcon { layout.selected.iconColor = color }
      layout.normal.titleTextAttributes = Self.attributes(unselectedLabel, font)
      layout.selected.titleTextAttributes = Self.attributes(selectedLabel, font)
      if let badge {
        layout.normal.badgeBackgroundColor = badge
        layout.selected.badgeBackgroundColor = badge
      }
    }
    return appearance
  }

  /// A Flutter asset (PNG/JPG) when given, else an SF Symbol.
  private func image(_ item: [String: Any], asset: String, symbol: String, size: CGFloat) -> UIImage? {
    if let path = item[asset] as? String, let image = assetImage(path, size: size) {
      return image
    }
    guard let name = item[symbol] as? String else { return nil }
    return UIImage(systemName: name)
  }

  /// Loads the sharpest variant Flutter bundled (3.0x/, 2.0x/, then the base
  /// file) and scales it to `size` points tall.
  private func assetImage(_ path: String, size: CGFloat) -> UIImage? {
    let url = URL(fileURLWithPath: path)
    let dir = url.deletingLastPathComponent().path
    let file = url.lastPathComponent
    let prefix = dir.isEmpty || dir == "." || dir == "/" ? "" : dir + "/"
    for variant in ["\(prefix)3.0x/\(file)", "\(prefix)2.0x/\(file)", path] {
      let key = registrar.lookupKey(forAsset: variant)
      guard let file = Bundle.main.path(forResource: key, ofType: nil),
            let image = UIImage(contentsOfFile: file),
            image.size.height > 0 else { continue }
      let width = size * image.size.width / image.size.height
      let format = UIGraphicsImageRendererFormat()
      format.scale = UIScreen.main.scale
      return UIGraphicsImageRenderer(size: CGSize(width: width, height: size), format: format)
        .image { _ in image.draw(in: CGRect(x: 0, y: 0, width: width, height: size)) }
    }
    return nil
  }

  /// Bakes `color` into the image, so the system can't recolour it. With no
  /// colour it stays a template the bar tints; `keep` leaves its own colours.
  private static func colored(_ image: UIImage?, _ color: UIColor?, keep: Bool) -> UIImage? {
    guard let image else { return nil }
    if keep { return image.withRenderingMode(.alwaysOriginal) }
    if let color { return image.withTintColor(color, renderingMode: .alwaysOriginal) }
    return image.withRenderingMode(.alwaysTemplate)
  }

  private static func attributes(_ color: UIColor?, _ font: UIFont?) -> [NSAttributedString.Key: Any] {
    var attributes: [NSAttributedString.Key: Any] = [:]
    if let color { attributes[.foregroundColor] = color }
    if let font { attributes[.font] = font }
    return attributes
  }

  private static func font(_ params: GlassParams) -> UIFont? {
    let size = params.raw["labelFontSize"] as? Double
    let weight = params.raw["labelFontWeight"] as? Int
    guard size != nil || weight != nil else { return nil }
    let uiWeight: UIFont.Weight
    switch weight ?? 500 {
    case ..<200: uiWeight = .ultraLight
    case ..<300: uiWeight = .thin
    case ..<400: uiWeight = .light
    case ..<500: uiWeight = .regular
    case ..<600: uiWeight = .medium
    case ..<700: uiWeight = .semibold
    case ..<800: uiWeight = .bold
    case ..<900: uiWeight = .heavy
    default: uiWeight = .black
    }
    return .systemFont(ofSize: CGFloat(size ?? 10), weight: uiWeight)
  }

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
