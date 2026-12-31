import 'dart:async';

import 'package:clixade_liquid_glass/clixade_liquid_glass.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// A self-playing demo, used to record the README media. Shows the containers,
/// the buttons and the tab bar in turn, 12 seconds each:
///
/// ```sh
/// flutter run -t lib/showcase.dart
/// ```
const _secondsPerScene = 12;

void main() => runApp(
  const MaterialApp(debugShowCheckedModeBanner: false, home: Showcase()),
);

class Showcase extends StatefulWidget {
  const Showcase({super.key});

  @override
  State<Showcase> createState() => _ShowcaseState();
}

class _ShowcaseState extends State<Showcase>
    with SingleTickerProviderStateMixin {
  // One loop: the background scrolls down and back.
  late final _scroll = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat(reverse: true);
  late final Timer _timer;
  final _buttonKeys = List.generate(4, (_) => GlobalKey());
  int _step = 0;

  int get _scene => _step ~/ _secondsPerScene % 3;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _step++);
      if (_scene == 1) _press(_buttonKeys[_step % 4]);
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _scroll.dispose();
    super.dispose();
  }

  /// A real pointer down and up on the button, so its press animation plays.
  Future<void> _press(GlobalKey key) async {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final position = box.localToGlobal(box.size.center(Offset.zero));
    final pointer = 100 + _step;
    final binding = GestureBinding.instance;
    binding.handlePointerEvent(
      PointerDownEvent(pointer: pointer, position: position),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    binding.handlePointerEvent(
      PointerUpEvent(pointer: pointer, position: position),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _scroll,
            builder: (_, _) => _Backdrop(
              offset: Curves.easeInOut.transform(_scroll.value) * 220,
            ),
          ),
          SafeArea(
            child: switch (_scene) {
              1 => _buttons(),
              2 => _tabBar(),
              _ => _containers(),
            },
          ),
        ],
      ),
    );
  }

  static const _title = TextStyle(fontSize: 22, fontWeight: FontWeight.w700);

  Widget _containers() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          const GlassContainer(
            width: double.infinity,
            height: 150,
            borderRadius: 32,
            padding: EdgeInsets.all(24),
            alignment: Alignment.centerLeft,
            child: Text('Regular glass', style: _title),
          ),
          const GlassContainer(
            width: double.infinity,
            height: 150,
            borderRadius: 32,
            style: GlassStyle.clear,
            padding: EdgeInsets.all(24),
            alignment: Alignment.centerLeft,
            child: Text('Clear glass', style: _title),
          ),
          GlassContainer(
            width: double.infinity,
            height: 80,
            shape: GlassShape.capsule,
            tintColor: Colors.blue.withValues(alpha: .25),
            alignment: Alignment.center,
            child: const Text('Tinted capsule', style: _title),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              GlassContainer(
                width: 100,
                height: 100,
                shape: GlassShape.circle,
                alignment: Alignment.center,
                child: Icon(Icons.wb_sunny_rounded, size: 40),
              ),
              GlassContainer(
                width: 100,
                height: 100,
                borderRadius: 28,
                brightness: GlassBrightness.dark,
                alignment: Alignment.center,
                child: Icon(Icons.nightlight, size: 40, color: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buttons() {
    void onTap() {}
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        GlassButton(
          key: _buttonKeys[0],
          onTap: onTap,
          height: 64,
          width: 260,
          pressedScale: .88,
          child: const Text('Continue', style: _title),
        ),
        GlassButton(
          key: _buttonKeys[1],
          onTap: onTap,
          height: 64,
          width: 260,
          pressedScale: .88,
          tintColor: Colors.pink.withValues(alpha: .3),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.favorite),
              SizedBox(width: 10),
              Text('Add to saved', style: _title),
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            GlassButton.icon(
              key: _buttonKeys[2],
              icon: Icons.camera_alt_rounded,
              onTap: onTap,
              size: 92,
            ),
            GlassButton.icon(
              key: _buttonKeys[3],
              icon: Icons.add,
              onTap: onTap,
              size: 92,
              style: GlassStyle.clear,
            ),
          ],
        ),
      ],
    );
  }

  Widget _tabBar() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: GlassTabBar(
          height: 64,
          selectedIndex: _step % 4,
          onTap: (_) {},
          tintColor: Colors.blue.shade700,
          items: const [
            GlassTabItem(
              title: 'Home',
              icon: 'house',
              selectedIcon: 'house.fill',
            ),
            GlassTabItem(
              title: 'Saved',
              icon: 'heart',
              selectedIcon: 'heart.fill',
              color: Colors.pink,
              badge: '3',
            ),
            GlassTabItem(
              title: 'Pro',
              icon: 'crown',
              selectedIcon: 'crown.fill',
              color: Colors.orange,
            ),
            GlassTabItem(
              title: 'Settings',
              icon: 'gearshape',
              selectedIcon: 'gearshape.fill',
            ),
          ],
          fallback: const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// Colourful cards, so the glass has something to refract.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.offset});

  final double offset;

  static const _colors = [
    [Color(0xFFFF9A5A), Color(0xFFFF4E78)],
    [Color(0xFF5AC8FA), Color(0xFF3568F0)],
    [Color(0xFF8BE36B), Color(0xFF14A98B)],
    [Color(0xFFFFD84D), Color(0xFFFF9500)],
    [Color(0xFFC58BFF), Color(0xFF6A4DF5)],
  ];

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF4F5FA),
      child: OverflowBox(
        alignment: Alignment.topCenter,
        maxHeight: double.infinity,
        child: Transform.translate(
          offset: Offset(0, -offset),
          child: Column(
            children: [
              for (var row = 0; row < 9; row++)
                Row(
                  children: [
                    for (var col = 0; col < 2; col++)
                      Expanded(
                        child: Container(
                          height: 150,
                          margin: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: _colors[(row * 2 + col) % 5],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
