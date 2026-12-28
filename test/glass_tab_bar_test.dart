import 'package:clixade_liquid_glass/clixade_liquid_glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Tests run off iOS 26, so the bar shows its fallback.
void main() {
  testWidgets('shows the fallback with every option set', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.bottomCenter,
          child: GlassTabBar(
            height: 64,
            selectedIndex: 0,
            onTap: (_) {},
            selectedIconColor: Colors.red,
            unselectedIconColor: Colors.grey,
            selectedLabelColor: Colors.black,
            unselectedLabelColor: Colors.blueGrey,
            labelStyle:
                const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            badgeColor: Colors.green,
            glassTintColor: Colors.blue.withValues(alpha: .15),
            items: const [
              GlassTabItem(title: 'A', iconAsset: 'assets/a.png'),
              GlassTabItem(
                  title: 'B', icon: 'heart', badge: '3', color: Colors.amber),
            ],
            fallback: const Text('fallback'),
          ),
        ),
      ),
    );
    expect(find.text('fallback'), findsOneWidget);
    expect(tester.getSize(find.byType(GlassTabBar)).height, 64);
  });

  test('an item needs an icon or an asset', () {
    expect(() => GlassTabItem(title: 'x'), throwsAssertionError);
  });
}
