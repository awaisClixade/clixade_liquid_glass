import 'package:flutter/material.dart';

import 'glass_container.dart';
import 'glass_support.dart';

/// A tappable [GlassContainer]: any Flutter [child] (text, icon, both) on
/// Apple's Liquid Glass, with a light press-down scale.
///
/// ```dart
/// GlassButton(
///   onTap: () {},
///   height: 48,
///   padding: const EdgeInsets.symmetric(horizontal: 20),
///   child: const Row(
///     mainAxisSize: MainAxisSize.min,
///     children: [Icon(Icons.camera_alt), SizedBox(width: 8), Text('Scan')],
///   ),
/// )
///
/// GlassButton.icon(icon: Icons.add, onTap: () {}, size: 56) // round
/// ```
///
/// Capsule-shaped by default. Off iOS 26 it shows the same frosted fallback
/// as [GlassContainer], or your own [fallback].
class GlassButton extends StatefulWidget {
  const GlassButton({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.width,
    this.height,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    this.margin,
    this.shape = GlassShape.capsule,
    this.borderRadius = 20,
    this.style = GlassStyle.regular,
    this.tintColor,
    this.brightness = GlassBrightness.light,
    this.pressedScale = .95,
    this.enabled = true,
    this.semanticLabel,
    this.fallback,
    this.fallbackColor,
    this.fallbackBlur = 14,
    this.fallbackBorder,
  });

  /// A round icon button, [size] across.
  GlassButton.icon({
    Key? key,
    required IconData icon,
    required VoidCallback? onTap,
    double size = 52,
    double? iconSize,
    Color? iconColor,
    Color? tintColor,
    GlassStyle style = GlassStyle.regular,
    GlassBrightness brightness = GlassBrightness.light,
    String? semanticLabel,
    EdgeInsetsGeometry? margin,
  }) : this(
          key: key,
          onTap: onTap,
          width: size,
          height: size,
          padding: EdgeInsets.zero,
          margin: margin,
          shape: GlassShape.circle,
          tintColor: tintColor,
          style: style,
          brightness: brightness,
          semanticLabel: semanticLabel,
          child: Center(
            child: Icon(icon, size: iconSize ?? size * .45, color: iconColor),
          ),
        );

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final GlassShape shape;

  /// Corner radius for [GlassShape.rectangle].
  final double borderRadius;

  final GlassStyle style;

  /// Tints the glass; keep its alpha low (around 0.1–0.3).
  final Color? tintColor;

  final GlassBrightness brightness;

  /// How far the button shrinks while pressed. 1 turns it off.
  final double pressedScale;

  /// Dimmed and untappable when false.
  final bool enabled;

  final String? semanticLabel;

  /// See [GlassContainer.fallback] and the frost settings that follow it.
  final Widget? fallback;
  final Color? fallbackColor;
  final double fallbackBlur;
  final BoxBorder? fallbackBorder;

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _pressed = false;

  bool get _active => widget.enabled && widget.onTap != null;

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final button = AnimatedScale(
      scale: _pressed ? widget.pressedScale : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOut,
      child: AnimatedOpacity(
        opacity: widget.enabled ? 1 : .5,
        duration: const Duration(milliseconds: 150),
        child: GlassContainer(
          width: widget.width,
          height: widget.height,
          padding: widget.padding,
          alignment: Alignment.center,
          shape: widget.shape,
          borderRadius: widget.borderRadius,
          style: widget.style,
          tintColor: widget.tintColor,
          brightness: widget.brightness,
          fallback: widget.fallback,
          fallbackColor: widget.fallbackColor,
          fallbackBlur: widget.fallbackBlur,
          fallbackBorder: widget.fallbackBorder,
          child: widget.child,
        ),
      ),
    );

    final tappable = Semantics(
      button: true,
      enabled: _active,
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _active ? (_) => _setPressed(true) : null,
        onTapUp: _active ? (_) => _setPressed(false) : null,
        onTapCancel: _active ? () => _setPressed(false) : null,
        onTap: _active ? widget.onTap : null,
        onLongPress: _active ? widget.onLongPress : null,
        child: button,
      ),
    );

    return widget.margin == null
        ? tappable
        : Padding(padding: widget.margin!, child: tappable);
  }
}
