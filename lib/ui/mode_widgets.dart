import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'board_controller.dart' show kW, kDx, kDy;
import 'tile_art.dart';
import 'tile_preview.dart';

/// Mod ekranları için ortak: tek bir taşı [top] dikdörtgenine (üst yüz) çizer.
void drawTileAt(Canvas c, TileArt a, int face, Rect top,
    {double alpha = 1, double dim = 0, Color? glow, double glowK = 1, bool back = false}) {
  final s = top.width / kW;
  final dx = kDx * s;
  final dy = kDy * s;
  final p = Paint()
    ..filterQuality = FilterQuality.medium
    ..color = Color.fromRGBO(255, 255, 255, alpha);
  void img(ui.Image i, Rect r) =>
      c.drawImageRect(i, Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble()), r, p);
  img(a.shadow, Rect.fromLTWH(top.left - 19 * s, top.top - 17 * s, top.width + dx + 40 * s, top.height + dy + 44 * s));
  img(a.body, Rect.fromLTWH(top.left, top.top, top.width + dx, top.height + dy));
  img(back ? a.back : a.face(face), top);
  final rr = RRect.fromRectAndRadius(top, Radius.circular(top.width * 0.13));
  if (dim > 0) {
    final full = RRect.fromRectAndRadius(
      Rect.fromLTWH(top.left, top.top, top.width + dx, top.height + dy),
      Radius.circular(top.width * 0.13),
    );
    c.drawRRect(full, Paint()..color = Color.fromRGBO(18, 28, 36, dim * alpha));
  }
  if (glow != null) {
    c.drawRRect(rr.inflate(2), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(3, top.width * 0.06)
      ..color = glow.withValues(alpha: 0.35 * glowK)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, top.width * 0.08));
    c.drawRRect(rr.inflate(1), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2, top.width * 0.035)
      ..color = glow.withValues(alpha: glowK));
  }
}

/// Taş görsel önbelleği (TilePreview ile aynı).
TileArt modeArt(TilePalette p, double res) => TilePreview.artFor(p, res);

/// Basit parçacık (mod ekranlarındaki patlamalar için).
class Spark2 {
  Offset p, v;
  double life;
  final double max, size;
  final Color color;
  Spark2(this.p, this.v, this.max, this.size, this.color) : life = max;
}

void burst(List<Spark2> out, Offset at, math.Random r, {int n = 22, List<Color>? colors}) {
  final cols = colors ?? const [Color(0xFFFFE082), Color(0xFFFFFFFF), Color(0xFF9BF0D4), Color(0xFFFFB74D)];
  for (var k = 0; k < n; k++) {
    final a = r.nextDouble() * math.pi * 2;
    final sp = 120 + r.nextDouble() * 380;
    out.add(Spark2(at, Offset(math.cos(a), math.sin(a)) * sp, 0.45 + r.nextDouble() * 0.35, 2.5 + r.nextDouble() * 4,
        cols[k % cols.length]));
  }
}

void tickSparks(List<Spark2> s, double dt) {
  for (final p in s) {
    p.life -= dt;
    p.v = p.v * math.exp(-2.5 * dt) + Offset(0, 300 * dt);
    p.p += p.v * dt;
  }
  s.removeWhere((p) => p.life <= 0);
}

void paintSparks(Canvas c, List<Spark2> s) {
  final paint = Paint()..blendMode = BlendMode.plus;
  for (final p in s) {
    final l = (p.life / p.max).clamp(0.0, 1.0);
    c.drawCircle(p.p, p.size * (0.5 + 0.5 * l), paint..color = p.color.withValues(alpha: l));
  }
}

/// Mod ekranlarındaki sonuç kartı.
class ModeResultCard extends StatelessWidget {
  final IconData icon;
  final String title, message;
  final List<Widget> actions;
  final Color color;
  const ModeResultCard(
      {super.key, required this.icon, required this.title, required this.message, required this.actions, this.color = const Color(0xFF1F7A63)});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withValues(alpha: 0.45),
      alignment: Alignment.center,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutBack,
        builder: (_, v, ch) => Transform.scale(scale: 0.75 + 0.25 * v, child: Opacity(opacity: v.clamp(0, 1), child: ch)),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 380),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBF0),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFE2A93B), width: 2),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: color),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: Colors.black54)),
            const SizedBox(height: 18),
            Wrap(spacing: 10, runSpacing: 10, alignment: WrapAlignment.center, children: actions),
          ]),
        ),
      ),
    );
  }
}
