import 'package:clixade_liquid_glass/clixade_liquid_glass.dart';
import 'package:flutter/material.dart';

void main() => runApp(const MaterialApp(home: DemoPage()));

/// Every widget in the package over colourful content, so the glass has
/// something to refract. Run on an iOS 26+ device or simulator to see the
/// native glass; elsewhere the Flutter fallbacks show.
class DemoPage extends StatefulWidget {
  const DemoPage({super.key});

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  int _tab = 0;
  int _taps = 0;

  static const _blue = Color(0xFF0281C5);

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      body: Stack(
        children: [
          // Background to see the glass against.
          ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 70, 16, 160),
            itemCount: 30,
            itemBuilder: (_, i) => Container(
              height: 64,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.primaries[i % Colors.primaries.length].shade300,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),

          // A card: rounded rectangle, any size, Flutter content inside.
          Positioned(
            top: 90,
            left: 24,
            right: 24,
            child: GlassContainer(
              height: 140,
              borderRadius: 28,
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isLiquidGlassSupported ? 'Native Liquid Glass' : 'Fallback',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Button tapped $_taps times'),
                ],
              ),
            ),
          ),

          // A tinted capsule button with text and icon.
          Positioned(
            top: 260,
            left: 24,
            child: GlassButton(
              height: 52,
              tintColor: _blue.withValues(alpha: .25),
              onTap: () => setState(() => _taps++),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, color: _blue),
                  SizedBox(width: 8),
                  Text(
                    'Tap me',
                    style: TextStyle(color: _blue, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),

          // A round icon button, clear style.
          Positioned(
            top: 256,
            right: 24,
            child: GlassButton.icon(
              icon: Icons.camera_alt_rounded,
              iconColor: _blue,
              size: 60,
              style: GlassStyle.clear,
              onTap: () => setState(() => _taps++),
            ),
          ),

          // The tab bar, with a Flutter fallback.
          Positioned(
            left: 12,
            right: 12,
            bottom: bottom + 8,
            child: GlassTabBar(
              height: 64,
              selectedIndex: _tab,
              onTap: (i) => setState(() => _tab = i),
              tintColor: _blue,
              unselectedTintColor: Colors.grey,
              labelStyle: const TextStyle(fontWeight: FontWeight.w600),
              glassTintColor: _blue.withValues(alpha: .08),
              items: const [
                GlassTabItem(
                  title: 'Home',
                  icon: 'house',
                  selectedIcon: 'house.fill',
                ),
                GlassTabItem(
                  title: 'Profiles',
                  icon: 'person.crop.circle',
                  selectedIcon: 'person.crop.circle.fill',
                  badge: '2',
                ),
                GlassTabItem(
                  title: 'Meal',
                  icon: 'fork.knife',
                  color: Colors.orange,
                ),
              ],
              fallback: NavigationBar(
                height: 64,
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: const [
                  NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
                  NavigationDestination(
                    icon: Icon(Icons.person),
                    label: 'Profiles',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.restaurant),
                    label: 'Meal',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
