import 'package:clixade_liquid_glass/clixade_liquid_glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fallback path runs in tests (not iOS 26), and shares the layout.
void main() {
  testWidgets(
      'width without height inside a scroll view takes the child height',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                GlassContainer(
                  width: double.infinity,
                  padding: EdgeInsets.all(12),
                  child: SizedBox(height: 50, child: Text('card')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(GlassContainer)).height, 74);
  });

  testWidgets('a fixed height still fills the box', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: GlassContainer(
            width: 200,
            height: 120,
            alignment: Alignment.center,
            child: Text('x'),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(GlassContainer)), const Size(200, 120));
  });
}
