import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../models/tour.dart';

/// The picture of a tour, drawn in code instead of downloaded: works
/// offline, weighs nothing and every tour gets its own landscape (the tour
/// id seeds the shapes, the category chooses the scene).
class TourArt extends StatelessWidget {
  final Tour tour;
  final double borderRadius;

  const TourArt({super.key, required this.tour, this.borderRadius = 0});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _ScenePainter(tour.category, tour.id),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _ScenePainter extends CustomPainter {
  final TourCategory category;
  final int seed;

  _ScenePainter(this.category, this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(seed * 7919);
    switch (category) {
      case TourCategory.mountains:
        _mountains(canvas, size, r);
      case TourCategory.lakes:
        _lake(canvas, size, r);
      case TourCategory.canyons:
        _canyon(canvas, size, r);
      case TourCategory.steppe:
        _steppe(canvas, size, r);
      case TourCategory.cities:
        _city(canvas, size, r);
      case TourCategory.culture:
        _culture(canvas, size, r);
    }
  }

  // ---------------------------------------------------------------- helpers

  /// One of a few skies, chosen by the tour id: two lakes never look the same.
  List<Color> _pick(Random r, List<List<Color>> skies) =>
      skies[r.nextInt(skies.length)];

  void _sky(Canvas canvas, Size s, List<Color> colors) {
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(Offset.zero & s),
    );
  }

  void _sun(Canvas canvas, Size s, Random r, Color color, {double y = 0.28}) {
    final c = Offset(s.width * (0.2 + r.nextDouble() * 0.6), s.height * y);
    final radius = s.shortestSide * (0.09 + r.nextDouble() * 0.05);
    canvas.drawCircle(
      c,
      radius * 1.9,
      Paint()..color = color.withValues(alpha: 0.18),
    );
    canvas.drawCircle(c, radius, Paint()..color = color);
  }

  /// A jagged ridge from left to right; [base] and [height] are fractions.
  Path _ridge(Size s, Random r, double base, double height, int peaks) {
    final path = Path()..moveTo(0, s.height);
    path.lineTo(0, s.height * base);
    final step = s.width / peaks;
    for (var i = 0; i < peaks; i++) {
      final x = step * i + step / 2 + (r.nextDouble() - 0.5) * step * 0.4;
      final y = s.height * (base - height * (0.5 + r.nextDouble() * 0.5));
      path.lineTo(x, y);
      path.lineTo(
        step * (i + 1),
        s.height * (base - height * r.nextDouble() * 0.3),
      );
    }
    path.lineTo(s.width, s.height);
    path.close();
    return path;
  }

  void _fill(Canvas canvas, Path path, Color color) =>
      canvas.drawPath(path, Paint()..color = color);

  // ---------------------------------------------------------------- scenes

  void _mountains(Canvas canvas, Size s, Random r) {
    _sky(
      canvas,
      s,
      _pick(r, const [
        [Color(0xFF5DA9E9), Color(0xFFBFE3F5)],
        [Color(0xFFFF9A8B), Color(0xFFFFD1A9)], // dawn
        [Color(0xFF6A82FB), Color(0xFFFCE38A)],
      ]),
    );
    _sun(canvas, s, r, const Color(0xFFFFF3C4), y: 0.22);
    final back = _ridge(s, r, 0.62, 0.45, 3);
    _fill(canvas, back, const Color(0xFF7D93AE));
    // Snow caps: the same ridge clipped to its top part.
    canvas.save();
    canvas.clipPath(back);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, s.width, s.height * 0.36),
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
    canvas.restore();
    _fill(canvas, _ridge(s, r, 0.78, 0.3, 4), const Color(0xFF3E6B5A));
    _fill(canvas, _ridge(s, r, 0.92, 0.18, 6), const Color(0xFF24493B));
    _pines(canvas, s, r, 0.95, const Color(0xFF173528));
  }

  void _pines(Canvas canvas, Size s, Random r, double baseY, Color color) {
    final paint = Paint()..color = color;
    final count = 6 + r.nextInt(5);
    for (var i = 0; i < count; i++) {
      final x = r.nextDouble() * s.width;
      final h = s.height * (0.1 + r.nextDouble() * 0.1);
      final w = h * 0.45;
      final y = s.height * baseY + r.nextDouble() * s.height * 0.05;
      canvas.drawPath(
        Path()
          ..moveTo(x, y - h)
          ..lineTo(x - w / 2, y)
          ..lineTo(x + w / 2, y)
          ..close(),
        paint,
      );
    }
  }

  void _lake(Canvas canvas, Size s, Random r) {
    _sky(
      canvas,
      s,
      _pick(r, const [
        [Color(0xFF7CC6E8), Color(0xFFE3F4F7)],
        [Color(0xFFF7A072), Color(0xFFFDE2C3)], // sunrise
        [Color(0xFF3A6EA5), Color(0xFFA8D8EA)],
      ]),
    );
    _sun(canvas, s, r, Colors.white, y: 0.2);
    final back = _ridge(s, r, 0.58, 0.4, 3);
    _fill(canvas, back, const Color(0xFF6C8FA8));
    canvas.save();
    canvas.clipPath(back);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, s.width, s.height * 0.3),
      Paint()..color = Colors.white.withValues(alpha: 0.9),
    );
    canvas.restore();
    _fill(canvas, _ridge(s, r, 0.64, 0.2, 5), const Color(0xFF2F6B55));
    // Water.
    final water = Rect.fromLTWH(0, s.height * 0.62, s.width, s.height * 0.38);
    canvas.drawRect(
      water,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF2EC4C9), Color(0xFF0E7C86)],
        ).createShader(water),
    );
    final ripple = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..strokeWidth = max(1, s.height * 0.012)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < 5; i++) {
      final y = s.height * (0.7 + i * 0.06);
      final x = r.nextDouble() * s.width * 0.7;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + s.width * (0.1 + r.nextDouble() * 0.2), y),
        ripple,
      );
    }
    _pines(canvas, s, r, 0.64, const Color(0xFF1D4636));
  }

  void _canyon(Canvas canvas, Size s, Random r) {
    _sky(
      canvas,
      s,
      _pick(r, const [
        [Color(0xFFF6B26B), Color(0xFFFFE0B5)],
        [Color(0xFF5DA9E9), Color(0xFFFFE0B5)],
        [Color(0xFFE76F51), Color(0xFFF4D35E)],
      ]),
    );
    _sun(canvas, s, r, const Color(0xFFFFF5E1), y: 0.25);
    // Flat-topped mesas in three layers.
    const layers = [Color(0xFFD9774B), Color(0xFFB8532F), Color(0xFF8C3A22)];
    for (var l = 0; l < layers.length; l++) {
      final base = 0.55 + l * 0.15;
      final path = Path()..moveTo(0, s.height);
      var x = 0.0;
      path.lineTo(0, s.height * (base - 0.1));
      while (x < s.width) {
        final w = s.width * (0.12 + r.nextDouble() * 0.2);
        final top = s.height * (base - 0.08 - r.nextDouble() * 0.2);
        path.lineTo(x + w * 0.15, top);
        path.lineTo(x + w * 0.85, top);
        path.lineTo(x + w, s.height * base);
        x += w;
      }
      path.lineTo(s.width, s.height);
      path.close();
      _fill(canvas, path, layers[l]);
    }
    // River.
    final river = Path()
      ..moveTo(s.width * 0.35, s.height)
      ..quadraticBezierTo(
        s.width * 0.5,
        s.height * 0.9,
        s.width * 0.45,
        s.height * 0.86,
      )
      ..lineTo(s.width * 0.55, s.height * 0.86)
      ..quadraticBezierTo(
        s.width * 0.62,
        s.height * 0.92,
        s.width * 0.6,
        s.height,
      )
      ..close();
    _fill(canvas, river, const Color(0xFF3FA7B5));
  }

  void _steppe(Canvas canvas, Size s, Random r) {
    _sky(
      canvas,
      s,
      _pick(r, const [
        [Color(0xFF8EC5FC), Color(0xFFFCE7B2)],
        [Color(0xFFFF7E5F), Color(0xFFFEB47B)], // sunset
        [Color(0xFF4B79A1), Color(0xFFE0EAFC)],
      ]),
    );
    _sun(canvas, s, r, const Color(0xFFFFD36E), y: 0.42);
    void hill(double base, double amp, Color color) {
      final path = Path()..moveTo(0, s.height);
      path.lineTo(0, s.height * base);
      final phase = r.nextDouble() * pi;
      for (var x = 0.0; x <= s.width; x += s.width / 24) {
        path.lineTo(
          x,
          s.height * (base - amp * sin(x / s.width * pi * 1.6 + phase)),
        );
      }
      path.lineTo(s.width, s.height);
      path.close();
      _fill(canvas, path, color);
    }

    hill(0.66, 0.04, const Color(0xFFC9B46A));
    hill(0.76, 0.05, const Color(0xFFA9A24C));
    hill(0.88, 0.03, const Color(0xFF8A8A3A));
    // A yurt.
    final cx = s.width * (0.25 + r.nextDouble() * 0.5);
    final w = s.width * 0.16;
    final base = s.height * 0.8;
    final wallH = w * 0.38;
    canvas.drawRect(
      Rect.fromLTWH(cx - w / 2, base - wallH, w, wallH),
      Paint()..color = const Color(0xFFF7F1E3),
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx, base - wallH),
        width: w * 1.04,
        height: w * 0.7,
      ),
      pi,
      pi,
      true,
      Paint()..color = const Color(0xFFEDE3CC),
    );
    canvas.drawRect(
      Rect.fromLTWH(cx - w * 0.1, base - wallH * 0.8, w * 0.2, wallH * 0.8),
      Paint()..color = const Color(0xFFB5452F),
    );
    final band = Paint()
      ..color = const Color(0xFFB5452F)
      ..strokeWidth = max(1, w * 0.04);
    canvas.drawLine(
      Offset(cx - w / 2, base - wallH),
      Offset(cx + w / 2, base - wallH),
      band,
    );
  }

  void _city(Canvas canvas, Size s, Random r) {
    _sky(
      canvas,
      s,
      _pick(r, const [
        [Color(0xFF2B2E62), Color(0xFF9D5C8E), Color(0xFFF4A261)], // dusk
        [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)], // night
        [Color(0xFF355C7D), Color(0xFF6C5B7B), Color(0xFFC06C84)],
      ]),
    );
    // Stars.
    final star = Paint()..color = Colors.white.withValues(alpha: 0.8);
    for (var i = 0; i < 14; i++) {
      canvas.drawCircle(
        Offset(r.nextDouble() * s.width, r.nextDouble() * s.height * 0.35),
        max(0.6, s.shortestSide * 0.006),
        star,
      );
    }
    final window = Paint()..color = const Color(0xFFFFD780);
    void building(double x, double w, double h, Color color) {
      final rect = Rect.fromLTWH(x, s.height - h, w, h);
      canvas.drawRect(rect, Paint()..color = color);
      final cell = max(2.0, w / 5);
      for (var wy = rect.top + cell; wy < s.height - cell; wy += cell * 1.6) {
        for (
          var wx = rect.left + cell * 0.6;
          wx < rect.right - cell;
          wx += cell * 1.5
        ) {
          if (r.nextDouble() < 0.55) {
            canvas.drawRect(
              Rect.fromLTWH(wx, wy, cell * 0.7, cell * 0.8),
              window,
            );
          }
        }
      }
    }

    var x = 0.0;
    while (x < s.width) {
      final w = s.width * (0.07 + r.nextDouble() * 0.08);
      building(
        x,
        w,
        s.height * (0.2 + r.nextDouble() * 0.25),
        const Color(0xFF3C3F73),
      );
      x += w * 0.9;
    }
    // A tower with a golden sphere, like Bayterek.
    final tx = s.width * (0.3 + r.nextDouble() * 0.4);
    final towerTop = s.height * 0.28;
    final towerPaint = Paint()..color = const Color(0xFFECEFF4);
    canvas.drawPath(
      Path()
        ..moveTo(tx - s.width * 0.03, s.height)
        ..lineTo(tx - s.width * 0.008, towerTop)
        ..lineTo(tx + s.width * 0.008, towerTop)
        ..lineTo(tx + s.width * 0.03, s.height)
        ..close(),
      towerPaint,
    );
    final ball = s.shortestSide * 0.075;
    canvas.drawCircle(
      Offset(tx, towerTop - ball * 0.6),
      ball * 1.6,
      Paint()..color = const Color(0xFFFFC857).withValues(alpha: 0.25),
    );
    canvas.drawCircle(
      Offset(tx, towerTop - ball * 0.6),
      ball,
      Paint()..color = const Color(0xFFFFC857),
    );
    x = 0;
    while (x < s.width) {
      final w = s.width * (0.08 + r.nextDouble() * 0.1);
      building(
        x,
        w,
        s.height * (0.1 + r.nextDouble() * 0.18),
        const Color(0xFF23264F),
      );
      x += w;
    }
  }

  void _culture(Canvas canvas, Size s, Random r) {
    _sky(
      canvas,
      s,
      _pick(r, const [
        [Color(0xFF4FB3BF), Color(0xFFF3E1C0)],
        [Color(0xFFF2A65A), Color(0xFFF7E3C1)],
        [Color(0xFF7F7FD5), Color(0xFFE9E4F0)],
      ]),
    );
    _sun(canvas, s, r, const Color(0xFFFFF8E7), y: 0.2);
    // Sand.
    _fill(
      canvas,
      Path()
        ..moveTo(0, s.height * 0.82)
        ..quadraticBezierTo(
          s.width * 0.5,
          s.height * 0.76,
          s.width,
          s.height * 0.84,
        )
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close(),
      const Color(0xFFE2C48F),
    );
    // Mausoleum: walls, portal, turquoise dome.
    final cx = s.width * (0.4 + r.nextDouble() * 0.2);
    final w = s.width * 0.5;
    final base = s.height * 0.84;
    final wallH = s.height * 0.28;
    final wall = Paint()..color = const Color(0xFFC9A27A);
    canvas.drawRect(Rect.fromLTWH(cx - w / 2, base - wallH, w, wallH), wall);
    final domeR = w * 0.22;
    canvas.drawRect(
      Rect.fromLTWH(
        cx + w * 0.05,
        base - wallH - domeR * 0.35,
        domeR * 2,
        domeR * 0.4,
      ),
      wall,
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(cx + w * 0.05 + domeR, base - wallH - domeR * 0.35),
        radius: domeR,
      ),
      pi,
      pi,
      true,
      Paint()..color = const Color(0xFF1FA6A8),
    );
    // Portal with an arch.
    final pw = w * 0.36;
    final portal = Rect.fromLTWH(
      cx - w / 2 + w * 0.06,
      base - wallH * 1.35,
      pw,
      wallH * 1.35,
    );
    canvas.drawRect(portal, Paint()..color = const Color(0xFFB88A5E));
    final arch = Path()
      ..moveTo(portal.left + pw * 0.25, base)
      ..lineTo(portal.left + pw * 0.25, base - wallH * 0.7)
      ..quadraticBezierTo(
        portal.center.dx,
        base - wallH * 1.15,
        portal.right - pw * 0.25,
        base - wallH * 0.7,
      )
      ..lineTo(portal.right - pw * 0.25, base)
      ..close();
    _fill(canvas, arch, const Color(0xFF2E6E8E));
    // Tile band.
    canvas.drawRect(
      Rect.fromLTWH(cx - w / 2, base - wallH, w, wallH * 0.08),
      Paint()..color = const Color(0xFF1FA6A8),
    );
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.category != category || old.seed != seed;
}
