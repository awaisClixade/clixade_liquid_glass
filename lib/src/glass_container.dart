import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'glass_support.dart';

/// A box with Apple's Liquid Glass behind any Flutter content.
///
/// The glass is a native view; [child] is ordinary Flutter, drawn on top and
/// fully interactive. Size it like a Container: [width], [height], [padding],
/// [margin], [alignment], or let it hug its child.
///
/// ```dart
/// GlassContainer(
///   width: 220,
///   height: 120,
///   borderRadius: 24,
///   tintColor: Colors.blue.withValues(alpha: .2),
///   padding: const EdgeInsets.all(16),
///   child: const Text('Hello'),
/// )
/// ```
///
/// Off iOS 26 it draws a Flutter frosted box instead ([fallbackColor],
/// [fallbackBlur]), or your own widget via [fallback].
///
/// A native view is heavier than a Flutter one: use it for a handful of
/// elements on a screen, never for every item of a list.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.alignment,
    this.shape = GlassShape.rectangle,
    this.borderRadius = 20,
    this.style = GlassStyle.regular,
    this.tintColor,
    this.interactive = false,
    this.brightness = GlassBrightness.light,
    this.fallback,
    this.fallbackColor,
    this.fallbackBlur = 14,
    this.fallbackBorder,
  });

  final Widget? child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  /// Aligns [child] inside the box, as in Container.
  final AlignmentGeometry? alignment;

  final GlassShape shape;

  /// Corner radius for [GlassShape.rectangle].
  final double borderRadius;

  final GlassStyle style;

  /// Tints the glass. Its alpha sets the strength: keep it low (around
  /// 0.1–0.3) or the glass reads as a solid colour.
  final Color? tintColor;

  /// Lets the glass react to touch (iOS's own shimmer). Only reaches it where
  /// the Flutter [child] doesn't take the touch itself.
  final bool interactive;

  final GlassBrightness brightness;

  /// Replaces the whole frosted fallback off iOS 26. Gets the same size and
  /// margin; [child] isn't added to it.
  final Widget? fallback;

  /// Fallback frost colour. Translucent white by default.
  final Color? fallbackColor;

  /// Fallback blur strength.
  final double fallbackBlur;

  /// Fallback outline. A faint dark hairline by default.
  final BoxBorder? fallbackBorder;

  BorderRadius get _radius => shape == GlassShape.rectangle
      ? BorderRadius.circular(borderRadius)
      : BorderRadius.circular(9999);

  Widget _nativeGlass() {
    final tint = tintColor;
    final params = <String, Object>{
      'style': style.name,
      'shape': shape.name,
      'cornerRadius': borderRadius,
      'interactive': interactive,
      'brightness': brightness.name,
      if (tint != null) 'tintColor': glassHex(tint),
      if (tint != null) 'tintAlpha': tint.a,
    };

    final glass = UiKitView(
      // Params are read once at creation, so any change builds a fresh view.
      key: ValueKey(params.toString()),
      viewType: 'clixade_glass_effect',
      creationParams: params,
      creationParamsCodec: const StandardMessageCodec(),
      // When the glass itself responds, it gets its touches straight away,
      // as the tab bar does; otherwise Flutter's gesture arena holds quick
      // taps back from the native view.
      gestureRecognizers: interactive
          ? <Factory<OneSequenceGestureRecognizer>>{
              Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
            }
          : const <Factory<OneSequenceGestureRecognizer>>{},
    );

    // Touches go to Flutter (the child, or whatever is behind) unless the
    // glass is meant to respond to them itself.
    return interactive ? glass : IgnorePointer(child: glass);
  }

  Widget _frostedGlass() {
    final radius = _radius;
    final glass = BackdropFilter(
      filter: ImageFilter.blur(sigmaX: fallbackBlur, sigmaY: fallbackBlur),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fallbackColor ?? Colors.white.withValues(alpha: .45),
          borderRadius: shape == GlassShape.circle ? null : radius,
          shape:
              shape == GlassShape.circle ? BoxShape.circle : BoxShape.rectangle,
          border: fallbackBorder ??
              Border.all(color: Colors.black.withValues(alpha: .08)),
        ),
      ),
    );
    return shape == GlassShape.circle
        ? ClipOval(child: glass)
        : ClipRRect(borderRadius: radius, child: glass);
  }

  @override
  Widget build(BuildContext context) {
    final supported = isLiquidGlassSupported;

    Widget box;
    if (!supported && fallback != null) {
      box = SizedBox(width: width, height: height, child: fallback);
    } else {
      Widget content = child ?? const SizedBox.shrink();
      if (alignment != null) {
        content = Align(alignment: alignment!, child: content);
      }
      if (padding != null) content = Padding(padding: padding!, child: content);

      box = SizedBox(
        width: width,
        height: height,
        child: Stack(
          // Passthrough: the child gets exactly the box's constraints. With a
          // fixed height it fills it; without one it takes its own height.
          // `expand` broke the second case: width alone inside a scroll view
          // forced the child to an infinite height.
          fit: StackFit.passthrough,
          children: [
            Positioned.fill(
              child: supported ? _nativeGlass() : _frostedGlass(),
            ),
            content,
          ],
        ),
      );
    }

    return margin == null ? box : Padding(padding: margin!, child: box);
  }
}
