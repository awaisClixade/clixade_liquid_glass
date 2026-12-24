## 1.0.6

* Fix: `GlassTabBar`'s `unselectedTintColor` was ignored on iOS 26+, so
  inactive icons and labels stayed the system's dark colour. It now colours
  them on every iOS version.

## 1.0.5

* Fix: tapping a `GlassTabBar` tab did nothing; only a drag switched tabs.
  The native bar now gets its touches straight away instead of waiting on
  Flutter's gesture arena, which let quick taps expire first. The same applies
  to a `GlassContainer` with `interactive: true`.

## 1.0.4

* Fix: a `GlassContainer` (or `GlassButton`) given a width but no height
  inside a scroll view or Column threw "BoxConstraints forces an infinite
  height". It now takes its child's height.

## 1.0.3

* Copyright and author now Muhammad Awais. No code changes.
* README: install from pub.dev (`flutter pub add clixade_liquid_glass`).

## 1.0.2

* Listed on pub.dev for iOS only. No code changes; Android apps can still
  use it with the Flutter fallbacks.

## 1.0.1

* Listed for Android as well as iOS on pub.dev: on Android every widget runs
  its Flutter fallback. No code changes.

## 1.0.0

* `GlassContainer`: native Liquid Glass behind any Flutter content; size,
  padding, margin, shape (rectangle / capsule / circle), corner radius, style
  (regular / clear), tint and brightness.
* `GlassButton` and `GlassButton.icon`: tappable glass with a press scale.
* `GlassTabBar`: native UITabBar, with optional fixed height and width.
* Flutter fallback on Android and iOS < 26 (frosted blur, or your own widget).
