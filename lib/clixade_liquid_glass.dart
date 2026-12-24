/// Apple's native Liquid Glass for Clixade Flutter apps.
///
/// - [GlassContainer]: glass behind any Flutter content, any size and shape
/// - [GlassButton]: a tappable glass container (also `GlassButton.icon`)
/// - [GlassTabBar]: a native UITabBar
///
/// On iOS 26+ the glass is Apple's own (native views). On Android and older
/// iOS every widget shows a Flutter fallback, so one widget covers all
/// platforms. [isLiquidGlassSupported] tells which you're on.
library;

export 'src/glass_button.dart';
export 'src/glass_container.dart';
export 'src/glass_support.dart';
export 'src/glass_tab_bar.dart';
