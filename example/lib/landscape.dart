import 'dart:math';

import 'package:flutter/material.dart';

/// A painted landscape, standing in for a photo in the showcase.
class Scenery {
  const Scenery({
    required this.sky,
    required this.ridges,
    this.sun = const Offset(.68, .36),
    this.sunColor = const Color(0xFFFFF1D0),
    this.horizon = .48,
    this.roughness = .5,
    this.water,
    this.trees = false,
    this.stars = false,
    this.seed = 1,
  });

  final List<Color> sky;

  /// Back to front.
  final List<Color> ridges;
  final Offset sun;
  final Color sunColor;
  final double horizon;

  /// 0 is smooth dunes, 1 is jagged peaks.
  final double roughness;
  final Color? water;
  final bool trees;
  final bool stars;
  final int seed;

  static const fjord = Scenery(
    sky: [Color(0xFF274690), Color(0xFF8E7CC3), Color(0xFFFFB88A)],
    ridges: [
      Color(0xFF9C8CC0),
      Color(0xFF6D69A3),
      Color(0xFF454C84),
      Color(0xFF222E57),
    ],
    water: Color(0xFF41528C),
    sun: Offset(.7, .24),
    horizon: .37,
    roughness: 1.15,
    trees: true,
    seed: 11,
  );
  static const dunes = Scenery(
    sky: [Color(0xFF6CB6E4), Color(0xFFF9DDB1), Color(0xFFFFC27A)],
    ridges: [Color(0xFFEBAF72), Color(0xFFD98A4B), Color(0xFFB9622F)],
    roughness: .12,
    seed: 4,
  );
  static const lagoon = Scenery(
    sky: [Color(0xFF1C8FD6), Color(0xFF7FD3EC), Color(0xFFFDF0CF)],
    ridges: [Color(0xFF7FB9BE), Color(0xFF3B8E83), Color(0xFF1D6358)],
    water: Color(0xFF16A3B4),
    roughness: .45,
    sun: Offset(.3, .25),
    seed: 23,
  );
  static const forest = Scenery(
    sky: [Color(0xFFA9C9C4), Color(0xFFDDE7D6), Color(0xFFF7F0D8)],
    ridges: [
      Color(0xFF9DB9A8),
      Color(0xFF64907B),
      Color(0xFF356250),
      Color(0xFF173B31),
    ],
    roughness: .55,
    trees: true,
    seed: 8,
  );
  static const alps = Scenery(
    sky: [Color(0xFF3E7CC9), Color(0xFF9CC8EE), Color(0xFFFFE3D3)],
    ridges: [Color(0xFFC9D8EA), Color(0xFF7D99BF), Color(0xFF3F6350)],
    roughness: 1,
    trees: true,
    horizon: .42,
    seed: 31,
  );
  static const dusk = Scenery(
    sky: [
      Color(0xFF0F1440),
      Color(0xFF4B2E83),
      Color(0xFFC2517F),
      Color(0xFFFF9E6B),
    ],
    ridges: [
      Color(0xFF8C4A86),
      Color(0xFF55336F),
      Color(0xFF2E2152),
      Color(0xFF150F30),
    ],
    sun: Offset(.84, .13),
    sunColor: Color(0xFFFFE9D6),
    horizon: .56,
    roughness: .75,
    trees: true,
    stars: true,
    seed: 17,
  );
}

class Landscape extends StatelessWidget {
  const Landscape(this.scenery, {super.key});

  final Scenery scenery;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _LandscapePainter(scenery),
      size: Size.infinite,
    ),
  );
}

class _LandscapePainter extends CustomPainter {
  _LandscapePainter(this.s);

  final Scenery s;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final random = Random(s.seed);
    canvas.clipRect(rect);

    // Sky, reaching its last colour at the horizon.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment(0, s.horizon * 2 - .8),
          colors: s.sky,
        ).createShader(rect),
    );
    if (s.stars) {
      for (var i = 0; i < 90; i++) {
        final y = random.nextDouble() * .35;
        canvas.drawCircle(
          Offset(random.nextDouble() * size.width, y * size.height),
          .4 + random.nextDouble() * .8,
          Paint()
            ..color = Colors.white.withValues(
              alpha: (.35 - y) * 2.4 * random.nextDouble(),
            ),
        );
      }
    }

    final sun = Offset(s.sun.dx * size.width, s.sun.dy * size.height);
    final glow = size.longestSide * .4;
    canvas.drawCircle(
      sun,
      glow,
      Paint()
        ..shader = RadialGradient(
          colors: [
            s.sunColor.withValues(alpha: .75),
            s.sunColor.withValues(alpha: .2),
            s.sunColor.withValues(alpha: 0),
          ],
          stops: const [0, .35, 1],
        ).createShader(Rect.fromCircle(center: sun, radius: glow)),
    );
    canvas.drawCircle(
      sun,
      size.shortestSide * .055,
      Paint()..color = s.sunColor,
    );

    final n = s.ridges.length;
    final waterTop = size.height * (s.horizon + .16);
    for (var i = 0; i < n; i++) {
      final front = i == n - 1;
      if (front && s.water != null) _paintWater(canvas, size, waterTop, sun);

      final base = front && s.water != null
          ? size.height * .88
          : size.height * (s.horizon + i * (.4 / n));
      final height =
          size.height * (.05 + .16 * s.roughness) * (front ? .5 : 1 - i * .2);
      final ridge = _ridge(random, base, height);
      final path = Path()..moveTo(0, size.height);
      for (var x = 0; x < ridge.length; x++) {
        path.lineTo(x / (ridge.length - 1) * size.width, ridge[x]);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      // Haze gathers at the foot of the far ridges.
      final haze = Color.lerp(s.ridges[i], s.sky.last, front ? 0 : .55)!;
      canvas.drawPath(
        path,
        Paint()
          ..shader =
              LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [s.ridges[i], haze],
              ).createShader(
                Rect.fromLTWH(0, base - height, size.width, height * 2.6),
              ),
      );
      if (s.trees && i >= n - 2 && !(s.water != null && !front)) {
        _paintTrees(canvas, size, ridge, random, s.ridges[i], front ? 1 : .55);
      }
    }
  }

  void _paintWater(Canvas canvas, Size size, double top, Offset sun) {
    final rect = Rect.fromLTRB(0, top, size.width, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(s.water, s.sky.last, .6)!, s.water!],
          stops: const [0, .7],
        ).createShader(rect),
    );
    final random = Random(s.seed);
    for (var i = 0; i < 60; i++) {
      final t = i / 60;
      final spread = size.width * (.05 + t * .22);
      final width = size.width * (.03 + random.nextDouble() * .1);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(
              sun.dx + (random.nextDouble() - .5) * spread * 2,
              top + 2 + t * rect.height * .8,
            ),
            width: width,
            height: 1 + t * 1.5,
          ),
          const Radius.circular(2),
        ),
        Paint()..color = s.sunColor.withValues(alpha: .5 * (1 - t)),
      );
    }
  }

  void _paintTrees(
    Canvas canvas,
    Size size,
    List<double> ridge,
    Random random,
    Color color,
    double scale,
  ) {
    final paint = Paint()..color = color;
    final count = (size.width / size.height * 60 / scale).round().clamp(
      24,
      120,
    );
    for (var i = 0; i < count; i++) {
      final fx = random.nextDouble();
      final x = fx * size.width;
      final y = ridge[(fx * (ridge.length - 1)).round()] + 3;
      final h = size.height * (.025 + random.nextDouble() * .04) * scale;
      final tree = Path();
      for (var tier = 0; tier < 4; tier++) {
        final top = y - h + tier * h * .2;
        final half = h * (.08 + tier * .05);
        tree
          ..moveTo(x, top)
          ..lineTo(x - half, top + h * .36)
          ..lineTo(x + half, top + h * .36)
          ..close();
      }
      canvas.drawPath(tree, paint);
    }
  }

  /// Midpoint displacement: a natural-looking skyline.
  List<double> _ridge(Random random, double base, double height) {
    const count = 256;
    final y = List<double>.filled(count + 1, 0);
    y[0] = random.nextDouble() - .5;
    y[count] = random.nextDouble() - .5;
    var amplitude = 1.0;
    for (var step = count; step > 1; step ~/= 2) {
      for (var i = step ~/ 2; i < count; i += step) {
        y[i] =
            (y[i - step ~/ 2] + y[i + step ~/ 2]) / 2 +
            (random.nextDouble() - .5) * amplitude;
      }
      amplitude *= .28 + .24 * s.roughness;
    }
    return [for (final v in y) base + v * height];
  }

  @override
  bool shouldRepaint(_LandscapePainter old) => old.s != s;
}
