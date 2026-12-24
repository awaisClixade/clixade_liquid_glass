# clixade_liquid_glass

Apple's native **Liquid Glass** for Flutter apps, on any container, button or
tab bar, at any size.

| Widget | What it is |
|---|---|
| `GlassContainer` | Glass behind any Flutter content. Size, padding, margin, shape, radius, tint, style. |
| `GlassButton` | A tappable `GlassContainer` with a press animation. `GlassButton.icon` for round icon buttons. |
| `GlassTabBar` | A native iOS tab bar (UITabBar). |

On **iOS 26+** the glass is Apple's own (native UIKit views). On **Android and
older iOS** every widget shows a Flutter fallback: a frosted blur, or your own
widget. One widget covers all platforms; no `if (Platform.isIOS)` needed.

## Add it to an app

```sh
flutter pub add clixade_liquid_glass
```

or in `pubspec.yaml`:

```yaml
dependencies:
  clixade_liquid_glass: ^1.0.6
```

Then a **full rebuild** (`flutter clean`, then run): native
code isn't picked up by hot reload or hot restart. Nothing goes in
`AppDelegate`: the plugin registers itself. CocoaPods and Swift Package
Manager both work.

```dart
import 'package:clixade_liquid_glass/clixade_liquid_glass.dart';
```

## GlassContainer

```dart
GlassContainer(
  width: double.infinity,
  height: 140,
  borderRadius: 24,
  padding: const EdgeInsets.all(16),
  tintColor: Colors.blue.withValues(alpha: .2),
  child: const Text('Anything Flutter goes here'),
)
```

| Parameter | Default | Notes |
|---|---|---|
| `child` | — | Any Flutter widget, drawn on the glass and fully interactive. |
| `width`, `height` | hug the child | Like Container. |
| `padding`, `margin`, `alignment` | — | Like Container. |
| `shape` | `rectangle` | `rectangle`, `capsule` or `circle`. |
| `borderRadius` | `20` | For `rectangle`. |
| `style` | `regular` | `regular` (frosted) or `clear` (more transparent, for over images). |
| `tintColor` | none | Tints the glass. **Keep alpha low** (0.1–0.3), or it reads as solid colour. |
| `interactive` | `false` | iOS's own touch shimmer, where the child doesn't take the touch. |
| `brightness` | `light` | `light`, `dark` or `system`. Keep `light` in light-only apps. |
| `fallback` | frosted box | Your own widget off iOS 26 (gets the same size and margin). |
| `fallbackColor`, `fallbackBlur`, `fallbackBorder` | white 45%, 14, faint line | Tune the frosted fallback. |

## GlassButton

```dart
GlassButton(
  onTap: () {},
  height: 48,
  tintColor: AppColors.primary.withValues(alpha: .2),
  child: const Row(
    mainAxisSize: MainAxisSize.min,
    children: [Icon(Icons.camera_alt), SizedBox(width: 8), Text('Scan')],
  ),
)

GlassButton.icon(icon: Icons.add, onTap: () {}, size: 56, iconColor: Colors.blue)
```

Everything `GlassContainer` takes (default shape `capsule`, padding 20×12), plus:
`onTap`, `onLongPress`, `enabled` (dims and disables), `pressedScale`
(default 0.95; 1 turns it off), `semanticLabel`.

## GlassTabBar

```dart
GlassTabBar(
  height: 64,
  selectedIndex: index,
  onTap: (i) => setState(() => index = i),
  tintColor: AppColors.primary,      // selected tab
  unselectedTintColor: Colors.grey, // inactive tabs (icon + label)
  items: const [
    GlassTabItem(title: 'Home', icon: 'house', selectedIcon: 'house.fill'),
    GlassTabItem(title: 'Settings', icon: 'gearshape', selectedIcon: 'gearshape.fill'),
  ],
  fallback: MyFlutterBottomBar(index: index, onTap: ...),
)
```

| Parameter | Default | Notes |
|---|---|---|
| `items` | — | Icons are **SF Symbol** names (Apple's SF Symbols app). `selectedIcon` defaults to `icon`. |
| `selectedIndex`, `onTap` | — | Changing the index from Flutter moves the native selection too. |
| `height`, `width` | parent's size | Give it a height one way or another. |
| `tintColor` | system blue | Colour of the selected tab. |
| `unselectedTintColor` | system grey | Colour of inactive icons and labels. Works on iOS 26+ too (since 1.0.6). |
| `brightness` | `light` | As above. |
| `fallback` | nothing | Your Flutter bar off iOS 26. |

## Good to know

- **Glass needs Xcode 26+ and an iOS 26+ device.** Building with an older
  Xcode still works; every iOS then shows a native blur instead.
- `isLiquidGlassSupported` (or `GlassTabBar.isSupported`) is true on iOS 26+
  only, for branching elsewhere (e.g. different padding).
- Glass shows what's **behind** it: float it over content (Stack /
  Positioned, `Scaffold(extendBody: true)`). Over plain white it looks plain.
- Each glass widget is a native view, heavier than a Flutter one. Use them
  for a handful of elements per screen: **never inside list items**.
- Changing a parameter rebuilds that native view; fine for occasional
  changes, avoid animating them every frame.
- Test dialogs, bottom sheets and page transitions over glass widgets;
  platform-view issues tend to show up there.
- App SVG/PNG icons can't go in the native tab bar; pick the closest SF
  Symbols. `GlassContainer` / `GlassButton` take any Flutter child.

See `example/` for a runnable demo of all three.

## License

MIT, see [LICENSE](LICENSE). Copyright (c) 2026 Muhammad Awais.
