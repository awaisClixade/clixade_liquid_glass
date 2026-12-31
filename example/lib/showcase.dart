import 'dart:async';
import 'dart:math';

import 'package:clixade_liquid_glass/clixade_liquid_glass.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'landscape.dart';

/// A self-playing demo, used to record the README media. Shows three app
/// screens in turn, 11 seconds each: a travel app (tab bar), a destination
/// page (buttons) and a weather app (containers).
///
/// ```sh
/// flutter run -t lib/showcase.dart
/// ```
const _secondsPerScene = 11;

/// Everything on screen repeats after this long, so a clip of this length
/// loops cleanly.
const _loopSeconds = 8;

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
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(seconds: _loopSeconds),
  )..repeat();
  late final Timer _timer;
  int _second = 0;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => setState(() => _second++),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final beat = _second % _loopSeconds;
    return switch (_second ~/ _secondsPerScene % 3) {
      0 => TravelScreen(loop: _loop, beat: beat),
      1 => DestinationScreen(loop: _loop, beat: beat),
      _ => WeatherScreen(loop: _loop),
    };
  }
}

const _ink = Color(0xFF14213D);
const _muted = Color(0xFF7A8499);
const _accent = Color(0xFFE4572E);

TextStyle _text(double size, FontWeight weight, [Color color = _ink]) =>
    TextStyle(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: size > 24 ? -.6 : -.2,
    );

// ---------------------------------------------------------------------------
// Travel app: GlassTabBar over scrolling content.

class _Place {
  const _Place(this.name, this.country, this.price, this.rating, this.scenery);

  final String name;
  final String country;
  final int price;
  final String rating;
  final Scenery scenery;
}

const _places = [
  _Place('Fjord Cabin', 'Norway', 240, '4.9', Scenery.fjord),
  _Place('Desert Camp', 'Morocco', 130, '4.8', Scenery.dunes),
  _Place('Lagoon Villa', 'Maldives', 420, '5.0', Scenery.lagoon),
  _Place('Forest Lodge', 'Canada', 165, '4.7', Scenery.forest),
  _Place('Alpine Hut', 'Switzerland', 210, '4.9', Scenery.alps),
  _Place('Sunset Ridge', 'Peru', 145, '4.8', Scenery.dusk),
];

class TravelScreen extends StatelessWidget {
  const TravelScreen({super.key, required this.loop, required this.beat});

  final Animation<double> loop;
  final int beat;

  @override
  Widget build(BuildContext context) {
    // Explore for half the loop, then Saved, then Trips.
    final tab = beat < 4 ? 0 : (beat < 6 ? 1 : 2);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F6F3),
        body: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: KeyedSubtree(
                key: ValueKey(tab),
                child: AnimatedBuilder(
                  animation: loop,
                  builder: (_, child) => OverflowBox(
                    alignment: Alignment.topCenter,
                    maxHeight: double.infinity,
                    child: Transform.translate(
                      offset: Offset(0, -_scroll(tab)),
                      child: child,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 72, 20, 0),
                    child: switch (tab) {
                      0 => _explore(),
                      1 => _saved(),
                      _ => _trips(),
                    },
                  ),
                ),
              ),
            ),
            // Fades the content out under the status bar.
            const Align(
              alignment: Alignment.topCenter,
              child: SizedBox(
                height: 78,
                width: double.infinity,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [.65, 1],
                      colors: [Color(0xFFF7F6F3), Color(0x00F7F6F3)],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 26,
              child: GlassTabBar(
                height: 64,
                selectedIndex: tab,
                onTap: (_) {},
                tintColor: _accent,
                items: const [
                  GlassTabItem(
                    title: 'Explore',
                    icon: 'safari',
                    selectedIcon: 'safari.fill',
                  ),
                  GlassTabItem(
                    title: 'Saved',
                    icon: 'heart',
                    selectedIcon: 'heart.fill',
                  ),
                  GlassTabItem(
                    title: 'Trips',
                    icon: 'suitcase',
                    selectedIcon: 'suitcase.fill',
                    badge: '2',
                  ),
                  GlassTabItem(
                    title: 'Profile',
                    icon: 'person.crop.circle',
                    selectedIcon: 'person.crop.circle.fill',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  double _scroll(int tab) {
    final t = loop.value;
    if (tab == 0) return sin((t * 2).clamp(0, 1) * pi) * 330;
    return sin(((t - .5) * 4 % 1).clamp(0, 1) * pi) * 90;
  }

  Widget _explore() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Good morning',
                    style: _text(15, FontWeight.w500, _muted),
                  ),
                  Text('Where to next?', style: _text(31, FontWeight.w800)),
                ],
              ),
            ),
            const CircleAvatar(
              radius: 22,
              backgroundColor: Color(0xFFFFD9C7),
              child: Icon(Icons.person_rounded, color: _accent),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: _card(16),
          child: Row(
            children: [
              const Icon(Icons.search_rounded, color: _muted),
              const SizedBox(width: 10),
              Text(
                'Search destinations',
                style: _text(16, FontWeight.w500, _muted),
              ),
              const Spacer(),
              const Icon(Icons.tune_rounded, color: _ink, size: 20),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final (i, label) in [
              'All',
              'Mountains',
              'Beach',
              'Desert',
            ].indexed)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: _card(20, i == 0 ? _ink : Colors.white),
                child: Text(
                  label,
                  style: _text(
                    14,
                    FontWeight.w600,
                    i == 0 ? Colors.white : _ink,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        _PlaceCard(_places[0], height: 250, large: true, saved: true),
        const SizedBox(height: 22),
        Text('Popular stays', style: _text(21, FontWeight.w700)),
        const SizedBox(height: 12),
        for (final row in const [
          [1, 2],
          [3, 4],
          [5, 0],
          [2, 1],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Expanded(child: _PlaceCard(_places[row[0]], height: 210)),
                const SizedBox(width: 14),
                Expanded(
                  child: _PlaceCard(
                    _places[row[1]],
                    height: 210,
                    saved: row[1] == 2,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _saved() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Saved', style: _text(34, FontWeight.w800)),
        Text('4 places', style: _text(15, FontWeight.w500, _muted)),
        const SizedBox(height: 16),
        for (final i in const [2, 4, 5, 3])
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: _PlaceCard(
              _places[i],
              height: 230,
              large: true,
              saved: true,
            ),
          ),
      ],
    );
  }

  Widget _trips() {
    const trips = [
      (0, '12 – 18 Jan', 'In 12 days'),
      (4, '3 – 9 Mar', 'Confirmed'),
      (1, '20 – 26 Apr', 'Draft'),
      (3, '2 – 8 Jun', 'Draft'),
      (5, '14 – 21 Sep', 'Draft'),
      (2, '1 – 7 Nov', 'Draft'),
      (0, '10 – 16 Dec', 'Draft'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your trips', style: _text(34, FontWeight.w800)),
        Text('2 upcoming', style: _text(15, FontWeight.w500, _muted)),
        const SizedBox(height: 16),
        for (final (place, dates, status) in trips)
          Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(12),
            decoration: _card(24),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 96,
                    height: 96,
                    child: Landscape(_places[place].scenery),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _places[place].name,
                        style: _text(18, FontWeight.w700),
                      ),
                      const SizedBox(height: 3),
                      Text(dates, style: _text(14, FontWeight.w500, _muted)),
                      const SizedBox(height: 8),
                      Text(
                        status,
                        style: _text(
                          13,
                          FontWeight.w700,
                          status == 'Draft' ? _muted : _accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: _muted),
              ],
            ),
          ),
      ],
    );
  }
}

BoxDecoration _card(double radius, [Color color = Colors.white]) =>
    BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0F14213D),
          blurRadius: 14,
          offset: Offset(0, 4),
        ),
      ],
    );

class _PlaceCard extends StatelessWidget {
  const _PlaceCard(
    this.place, {
    required this.height,
    this.large = false,
    this.saved = false,
  });

  final _Place place;
  final double height;
  final bool large;
  final bool saved;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Landscape(place.scenery),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x99000000)],
                ),
              ),
            ),
            Positioned(
              top: 14,
              right: 14,
              child: Icon(
                saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                color: saved ? const Color(0xFFFF5A5F) : Colors.white,
              ),
            ),
            Positioned(
              left: large ? 18 : 14,
              right: large ? 18 : 14,
              bottom: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    large ? '${place.name}, ${place.country}' : place.name,
                    style: _text(
                      large ? 21 : 17,
                      FontWeight.w700,
                      Colors.white,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        '\$${place.price} / night',
                        style: _text(13, FontWeight.w500, Colors.white),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: Color(0xFFFFC857),
                      ),
                      Text(
                        place.rating,
                        style: _text(13, FontWeight.w600, Colors.white),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Destination page: GlassButtons over a full-screen landscape.

class DestinationScreen extends StatefulWidget {
  const DestinationScreen({super.key, required this.loop, required this.beat});

  final Animation<double> loop;
  final int beat;

  @override
  State<DestinationScreen> createState() => _DestinationScreenState();
}

class _DestinationScreenState extends State<DestinationScreen> {
  final _heart = GlobalKey();
  final _share = GlobalKey();
  final _guests = GlobalKey();
  final _book = GlobalKey();
  bool _saved = false;
  int _count = 2;

  @override
  void didUpdateWidget(DestinationScreen old) {
    super.didUpdateWidget(old);
    if (old.beat == widget.beat) return;
    // Pressed twice per loop where a press changes something, so the clip
    // ends as it began.
    final key = switch (widget.beat) {
      0 || 4 => _heart,
      1 || 5 => _guests,
      2 => _share,
      3 || 7 => _book,
      _ => null,
    };
    if (key != null) _press(key);
  }

  /// A real pointer down and up on the button, so its press animation plays.
  Future<void> _press(GlobalKey key) async {
    final box = key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final position = box.localToGlobal(box.size.center(Offset.zero));
    final pointer = 100 + widget.beat;
    final binding = GestureBinding.instance;
    binding.handlePointerEvent(
      PointerDownEvent(pointer: pointer, position: position),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    binding.handlePointerEvent(
      PointerUpEvent(pointer: pointer, position: position),
    );
  }

  @override
  Widget build(BuildContext context) {
    const white = Colors.white;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Drifts slowly, so the glass keeps refracting something new.
            AnimatedBuilder(
              animation: widget.loop,
              builder: (_, child) => Transform.translate(
                offset: Offset(sin(widget.loop.value * 2 * pi) * 26, 0),
                child: Transform.scale(scale: 1.15, child: child),
              ),
              child: const Landscape(Scenery.fjord),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment(0, -.1),
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00101833), Color(0xCC101833)],
                ),
              ),
            ),
            Positioned(
              top: 70,
              left: 20,
              right: 20,
              child: Row(
                children: [
                  _round(Icons.arrow_back_ios_new_rounded, null),
                  const Spacer(),
                  _round(Icons.ios_share_rounded, _share),
                  const SizedBox(width: 12),
                  _round(
                    _saved
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    _heart,
                    color: _saved ? const Color(0xFFFF6B70) : white,
                    onTap: () => setState(() => _saved = !_saved),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              bottom: 44,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NORWAY',
                    style: _text(
                      13,
                      FontWeight.w700,
                      white,
                    ).copyWith(letterSpacing: 3),
                  ),
                  const SizedBox(height: 6),
                  Text('Fjord Cabin', style: _text(42, FontWeight.w800, white)),
                  const SizedBox(height: 8),
                  Text(
                    'A quiet timber cabin above the water, with a sauna and '
                    'a private jetty.',
                    style: _text(
                      16,
                      FontWeight.w400,
                      const Color(0xE6FFFFFF),
                    ).copyWith(height: 1.4),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: Color(0xFFFFC857),
                        size: 20,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '4.9 (143)',
                        style: _text(15, FontWeight.w600, white),
                      ),
                      const Spacer(),
                      GlassButton(
                        key: _guests,
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        pressedScale: .9,
                        brightness: GlassBrightness.dark,
                        onTap: () =>
                            setState(() => _count = _count == 2 ? 3 : 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.group_rounded,
                              color: white,
                              size: 19,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$_count guests',
                              style: _text(15, FontWeight.w600, white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  GlassButton(
                    key: _book,
                    width: double.infinity,
                    height: 62,
                    pressedScale: .94,
                    tintColor: _accent.withValues(alpha: .6),
                    brightness: GlassBrightness.dark,
                    onTap: () {},
                    child: Row(
                      children: [
                        Text(
                          'Book now',
                          style: _text(18, FontWeight.w700, white),
                        ),
                        const Spacer(),
                        Text(
                          '\$240 / night',
                          style: _text(16, FontWeight.w600, white),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _round(
    IconData icon,
    Key? key, {
    Color color = Colors.white,
    VoidCallback? onTap,
  }) {
    return GlassButton(
      key: key,
      onTap: onTap ?? () {},
      width: 50,
      height: 50,
      padding: EdgeInsets.zero,
      shape: GlassShape.circle,
      style: GlassStyle.clear,
      brightness: GlassBrightness.dark,
      pressedScale: .84,
      child: Center(child: Icon(icon, color: color, size: 22)),
    );
  }
}

// ---------------------------------------------------------------------------
// Weather app: GlassContainers scrolling over a landscape.

class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key, required this.loop});

  final Animation<double> loop;

  static const _white = Colors.white;
  static const _soft = Color(0xB3FFFFFF);

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const Landscape(Scenery.dusk),
            AnimatedBuilder(
              animation: loop,
              builder: (_, child) => OverflowBox(
                alignment: Alignment.topCenter,
                maxHeight: double.infinity,
                child: Transform.translate(
                  offset: Offset(0, -_scroll),
                  child: child,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 84, 20, 0),
                child: Column(
                  children: [
                    // Gone before it reaches the status bar.
                    AnimatedBuilder(
                      animation: loop,
                      builder: (_, child) => Opacity(
                        opacity: (1 - _scroll / 60).clamp(0, 1),
                        child: child,
                      ),
                      child: _header(),
                    ),
                    const SizedBox(height: 30),
                    _hourly(),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _metric(
                            Icons.air_rounded,
                            'WIND',
                            '12 km/h',
                            'From the west',
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: _metric(
                            Icons.water_drop_rounded,
                            'HUMIDITY',
                            '46%',
                            'Dew point 6°',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _week(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  double get _scroll => (1 - cos(loop.value * 2 * pi)) * 80;

  Widget _header() => Column(
    children: [
      Text('Cusco', style: _text(30, FontWeight.w500, _white)),
      Text(
        '18°',
        style: _text(96, FontWeight.w200, _white).copyWith(height: 1.1),
      ),
      Text('Clear evening', style: _text(18, FontWeight.w600, _white)),
      const SizedBox(height: 4),
      Text('H:22°   L:9°', style: _text(17, FontWeight.w500, _soft)),
    ],
  );

  Widget _label(IconData icon, String text) => Row(
    children: [
      Icon(icon, color: _soft, size: 15),
      const SizedBox(width: 6),
      Text(text, style: _text(12, FontWeight.w600, _soft)),
    ],
  );

  Widget _hourly() {
    const hours = [
      ('Now', Icons.wb_twilight_rounded, '18°'),
      ('19', Icons.nights_stay_rounded, '16°'),
      ('20', Icons.nights_stay_rounded, '15°'),
      ('21', Icons.cloud_rounded, '13°'),
      ('22', Icons.cloud_rounded, '12°'),
      ('23', Icons.nights_stay_rounded, '11°'),
    ];
    return GlassContainer(
      width: double.infinity,
      borderRadius: 26,
      brightness: GlassBrightness.dark,
      style: GlassStyle.clear,
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          _label(Icons.schedule_rounded, 'HOURLY FORECAST'),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (hour, icon, temperature) in hours)
                Column(
                  children: [
                    Text(hour, style: _text(14, FontWeight.w600, _white)),
                    const SizedBox(height: 10),
                    Icon(icon, color: const Color(0xFFFFD27A), size: 24),
                    const SizedBox(height: 10),
                    Text(
                      temperature,
                      style: _text(17, FontWeight.w600, _white),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(IconData icon, String label, String value, String note) {
    return GlassContainer(
      height: 140,
      borderRadius: 26,
      brightness: GlassBrightness.dark,
      style: GlassStyle.clear,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label(icon, label),
          const SizedBox(height: 10),
          Text(value, style: _text(28, FontWeight.w500, _white)),
          const Spacer(),
          Text(note, style: _text(14, FontWeight.w500, _white)),
        ],
      ),
    );
  }

  Widget _week() {
    const days = [
      ('Today', Icons.wb_sunny_rounded, 9, 22),
      ('Fri', Icons.cloud_rounded, 8, 19),
      ('Sat', Icons.wb_sunny_rounded, 10, 23),
      ('Sun', Icons.grain_rounded, 7, 16),
      ('Mon', Icons.wb_sunny_rounded, 9, 21),
    ];
    return GlassContainer(
      width: double.infinity,
      borderRadius: 26,
      brightness: GlassBrightness.dark,
      style: GlassStyle.clear,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      child: Column(
        children: [
          _label(Icons.calendar_month_rounded, '5-DAY FORECAST'),
          const SizedBox(height: 6),
          for (final (day, icon, low, high) in days)
            SizedBox(
              height: 42,
              child: Row(
                children: [
                  SizedBox(
                    width: 58,
                    child: Text(day, style: _text(17, FontWeight.w600, _white)),
                  ),
                  Icon(icon, color: const Color(0xFFFFD27A), size: 21),
                  const SizedBox(width: 18),
                  Text('$low°', style: _text(16, FontWeight.w500, _soft)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (_, box) => Stack(
                        children: [
                          Container(
                            height: 5,
                            decoration: BoxDecoration(
                              color: const Color(0x33FFFFFF),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          Container(
                            height: 5,
                            margin: EdgeInsets.only(
                              left: box.maxWidth * (low - 6) / 18,
                              right: box.maxWidth * (24 - high) / 18,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              gradient: const LinearGradient(
                                colors: [Color(0xFF7FD3EC), Color(0xFFFFB347)],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('$high°', style: _text(16, FontWeight.w600, _white)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
