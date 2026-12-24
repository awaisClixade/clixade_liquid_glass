import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_support.dart';

/// One tab. [icon] and [selectedIcon] are SF Symbol names, as listed in
/// Apple's SF Symbols app (e.g. `house` / `house.fill`).
class GlassTabItem {
  const GlassTabItem({
    required this.title,
    required this.icon,
    String? selectedIcon,
  }) : selectedIcon = selectedIcon ?? icon;

  final String title;
  final String icon;
  final String selectedIcon;

  Map<String, String> _toMap() => {
        'title': title,
        'icon': icon,
        'selectedIcon': selectedIcon,
      };
}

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
    // A tab changed from Flutter (not a tap on the bar) still moves the native
    // selection. After a tap it is already there, so this is a no-op.
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      _channel?.invokeMethod('select', widget.selectedIndex);
    }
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
      final tint = widget.tintColor;
      final unselected = widget.unselectedTintColor;
      bar = UiKitView(
        // Creation params are read once, so new titles (a language change)
        // build a fresh native bar.
        key: ValueKey(widget.items.map((i) => i.title).join('|')),
        viewType: 'clixade_glass_tab_bar',
        creationParams: {
          'items': widget.items.map((i) => i._toMap()).toList(),
          'selectedIndex': widget.selectedIndex,
          if (tint != null) 'tintColor': glassHex(tint),
          if (unselected != null) 'unselectedTintColor': glassHex(unselected),
          'brightness': widget.brightness.name,
        },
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
