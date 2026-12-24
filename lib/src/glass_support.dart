import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// True on iOS 26 and later, where the native views draw Apple's Liquid Glass.
/// Everywhere else (Android, older iOS) the widgets show their fallback.
///
/// `Platform.operatingSystemVersion` reads like "Version 26.1 (Build …)" on
/// iOS; its first number is the major version.
bool get isLiquidGlassSupported {
  if (kIsWeb || !Platform.isIOS) return false;
  final match = RegExp(r'\d+').firstMatch(Platform.operatingSystemVersion);
  return (int.tryParse(match?.group(0) ?? '') ?? 0) >= 26;
}

/// Light or dark glass. [light] by default, which suits light-only apps:
/// [system] gives dark glass on a phone in dark mode.
enum GlassBrightness { light, dark, system }

/// Apple's two glass materials: [regular] is frosted and adapts to what's
/// behind it; [clear] is more transparent, for use over rich media.
enum GlassStyle { regular, clear }

/// Outline of a [GlassContainer] or [GlassButton]. [rectangle] uses the
/// widget's `borderRadius`; [capsule] and [circle] round fully.
enum GlassShape { rectangle, capsule, circle }

/// "#RRGGBB" for the native side; alpha travels separately.
String glassHex(Color color) {
  final rgb = color.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0')}';
}
