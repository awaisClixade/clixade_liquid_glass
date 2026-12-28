import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_support.dart';

/// One tab.
///
/// The icon is either an SF Symbol name ([icon], as listed in Apple's SF
/// Symbols app, e.g. `house` / `house.fill`) or a Flutter asset
/// ([iconAsset], a PNG or JPG declared in pubspec.yaml). Give one of the two.
class GlassTabItem {
  const GlassTabItem({
    required this.title,
    this.icon,
    this.selectedIcon,
    this.iconAsset,
    this.selectedIconAsset,
    this.keepIconColors = false,
    this.color,
    this.badge,
    this.badgeColor,
  }) : assert(
            icon != null || iconAsset != null, 'Give an icon or an iconAsset');

  final String title;

  /// SF Symbol for the tab. [selectedIcon] defaults to it.
  final String? icon;
  final String? selectedIcon;

  /// Asset path, e.g. `assets/nav/home.png`. Wins over [icon]. Flutter's
  /// 2.0x/ and 3.0x/ variants are used when present. [selectedIconAsset]
  /// defaults to it (or to [selectedIcon] when that is set).
  final String? iconAsset;
  final String? selectedIconAsset;

  /// Draw the icon in its own colours instead of the bar's icon colours,
  /// for multi-coloured artwork.
  final bool keepIconColors;

  /// This tab's colour when selected (icon and label). Overrides the bar's
  /// selected colours.
  final Color? color;

  /// Badge text: `'3'`, `'New'`, or `''` for a plain dot. Null hides it.
  final String? badge;

  /// Badge background. Defaults to the bar's `badgeColor`, then system red.
  final Color? badgeColor;

  Map<String, Object> _toMap() => {
        'title': title,
        if (icon != null) 'icon': icon!,
        if ((selectedIcon ?? icon) != null)
          'selectedIcon': (selectedIcon ?? icon)!,
        if (iconAsset != null) 'iconAsset': iconAsset!,
        if (selectedIconAsset != null) 'selectedIconAsset': selectedIconAsset!,
        if (selectedIconAsset == null &&
            selectedIcon == null &&
            iconAsset != null)
          'selectedIconAsset': iconAsset!,
        'keepIconColors': keepIconColors,
        ..._colorParam('color', color),
        if (badge != null) 'badge': badge!,
        ..._colorParam('badgeColor', badgeColor),
      };
}

/// "#RRGGBB" under [key] and the opacity under "`<key>Alpha`".
Map<String, Object> _colorParam(String key, Color? color) =>
    color == null ? const {} : {key: glassHex(color), '${key}Alpha': color.a};

/// A native iOS tab bar (UITabBar) with Apple's Liquid Glass.
///
/// ```dart
/// GlassTabBar(
///   height: 64,
///   selectedIndex: index,
///   onTap: (i) => setState(() => index = i),
///   tintColor: Colors.blue,
///   items: const [
///     GlassTabItem(title: 'Home', icon: 'house', selectedIcon: 'house.fill'),
///     GlassTabItem(title: 'Settings', icon: 'gearshape'),
///   ],
///   fallback: MyFlutterBottomBar(...), // Android and iOS < 26
/// )
/// ```
///
/// Float it over the content (a Stack, or Scaffold.extendBody): the glass
/// only shows what is behind it.
class GlassTabBar extends StatefulWidget {
  const GlassTabBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onTap,
    this.height,
    this.width,
    this.tintColor,
    this.unselectedTintColor,
    this.selectedIconColor,
    this.unselectedIconColor,
    this.selectedLabelColor,
    this.unselectedLabelColor,
    this.labelStyle,
    this.badgeColor,
    this.glassTintColor,
    this.assetIconSize = 25,
    this.brightness = GlassBrightness.light,
    this.fallback,
  });

  final List<GlassTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  /// Fixed size. Leave null to take the parent's (it must then be bounded).
  final double? height;
  final double? width;

  /// Colour of the selected tab. System blue when null.
  final Color? tintColor;

  /// Colour of the other tabs. System grey when null.
  final Color? unselectedTintColor;

  /// Selected / inactive icon colour. Default to [tintColor] /
  /// [unselectedTintColor].
  final Color? selectedIconColor;
  final Color? unselectedIconColor;

  /// Selected / inactive label colour. Default to [tintColor] /
  /// [unselectedTintColor].
  ///
  /// On iOS 26+ the system draws inactive labels itself (dark on light glass,
  /// light on dark) and Apple offers no way to change that, so
  /// [unselectedLabelColor] only shows before iOS 26. Inactive icons do
  /// follow [unselectedIconColor] everywhere.
  final Color? selectedLabelColor;
  final Color? unselectedLabelColor;

  /// Label font. Only `fontSize` and `fontWeight` are used: the native bar
  /// draws with the system font. Its colour is ignored (use the colours above).
  final TextStyle? labelStyle;

  /// Background of every badge (see [GlassTabItem.badge]). System red when
  /// null.
  final Color? badgeColor;

  /// Tints the bar's glass. **Keep alpha low** (0.1–0.3), or it reads as a
  /// solid bar.
  final Color? glassTintColor;

  /// Height in points of [GlassTabItem.iconAsset] icons. SF Symbols keep the
  /// system size.
  final double assetIconSize;

  final GlassBrightness brightness;

  /// Shown instead off iOS 26 (see [isSupported]). Nothing when null.
  final Widget? fallback;

  /// True on iOS 26 and later. Same as [isLiquidGlassSupported].
  static bool get isSupported => isLiquidGlassSupported;

  @override
  State<GlassTabBar> createState() => _GlassTabBarState();
}

class _GlassTabBarState extends State<GlassTabBar> {
  MethodChannel? _channel;

  @override
  void didUpdateWidget(covariant GlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final params = _params(widget);
    if (!_sameParams(_params(oldWidget), params)) {
      // Titles, icons, badges or colours changed: restyle the native bar in
      // place (it keeps its glass and position) rather than rebuilding it.
      _channel?.invokeMethod('update', params);
    } else if (oldWidget.selectedIndex != widget.selectedIndex) {
      // A tab changed from Flutter (not a tap on the bar) still moves the
      // native selection. After a tap it is already there: a no-op.
      _channel?.invokeMethod('select', widget.selectedIndex);
    }
  }

  static Map<String, Object> _params(GlassTabBar w) {
    final weight = w.labelStyle?.fontWeight;
    final fontSize = w.labelStyle?.fontSize;
    return {
      'items': w.items.map((i) => i._toMap()).toList(),
      'selectedIndex': w.selectedIndex,
      ..._colorParam('selectedIconColor', w.selectedIconColor ?? w.tintColor),
      ..._colorParam('unselectedIconColor',
          w.unselectedIconColor ?? w.unselectedTintColor),
      ..._colorParam('selectedLabelColor', w.selectedLabelColor ?? w.tintColor),
      ..._colorParam('unselectedLabelColor',
          w.unselectedLabelColor ?? w.unselectedTintColor),
      ..._colorParam('badgeColor', w.badgeColor),
      ..._colorParam('glassTintColor', w.glassTintColor),
      if (fontSize != null) 'labelFontSize': fontSize,
      if (weight != null) 'labelFontWeight': weight.value,
      'assetIconSize': w.assetIconSize,
      'brightness': w.brightness.name,
    };
  }

  static bool _sameParams(Map<String, Object> a, Map<String, Object> b) {
    // selectedIndex alone goes through 'select'.
    final x = Map.of(a)..remove('selectedIndex');
    final y = Map.of(b)..remove('selectedIndex');
    return _deepEquals(x, y);
  }

  static bool _deepEquals(Object? a, Object? b) {
    if (a is Map && b is Map) {
      return a.length == b.length &&
          a.keys.every((k) => b.containsKey(k) && _deepEquals(a[k], b[k]));
    }
    if (a is List && b is List) {
      if (a.length != b.length) return false;
      for (var i = 0; i < a.length; i++) {
        if (!_deepEquals(a[i], b[i])) return false;
      }
      return true;
    }
    return a == b;
  }

  @override
  void dispose() {
    _channel?.setMethodCallHandler(null);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget bar;
    if (!isLiquidGlassSupported) {
      bar = widget.fallback ?? const SizedBox.shrink();
    } else {
      bar = UiKitView(
        viewType: 'clixade_glass_tab_bar',
        creationParams: _params(widget),
        creationParamsCodec: const StandardMessageCodec(),
        // Claim every touch on the bar for the native view at once. Without
        // this Flutter holds touches back while its gesture arena decides; a
        // drag lasts long enough to get through, a quick tap doesn't, so taps
        // on the tabs did nothing.
        gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
          Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
        },
        onPlatformViewCreated: (id) {
          _channel = MethodChannel('clixade_glass_tab_bar_$id')
            ..setMethodCallHandler((call) async {
              if (call.method == 'onTap' && call.arguments is int) {
                widget.onTap(call.arguments as int);
              }
            });
        },
      );
    }

    if (widget.height == null && widget.width == null) return bar;
    return SizedBox(height: widget.height, width: widget.width, child: bar);
  }
}
