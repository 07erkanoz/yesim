// İkon üretici: `flutter test tool/icon/make_icon_test.dart`
// Yazılımsal çizimle (gradyan hatası olmadan) 1024 px PNG'ler üretir.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yesim/ui/tile_art.dart';

const _jadeLight = Color(0xFF34A585);
const _jade = Color(0xFF1C7560);
const _jadeDeep = Color(0xFF0A3A2F);
const _gold = Color(0xFFE2A93B);
const _goldLight = Color(0xFFFFE3A0);
const _ivory = Color(0xFFFFFCF3);
const _ivory2 = Color(0xFFEDE0C2);

void _background(Canvas c, double s) {
  final r = Offset.zero & Size(s, s);
  c.drawRect(r, Paint()
    ..shader = ui.Gradient.radial(Offset(s * 0.35, s * 0.3), s * 0.95, [_jadeLight, _jade, _jadeDeep], [0, 0.45, 1]));
  // Soluk sekiz köşeli yıldız kafesi
  final p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = s * 0.004
    ..color = _goldLight.withValues(alpha: 0.10);
  final cell = s / 5;
  for (var y = -cell; y < s + cell; y += cell) {
    for (var x = -cell; x < s + cell; x += cell) {
      final ctr = Offset(x + cell / 2, y + cell / 2);
      final star = Path();
      for (var k = 0; k < 16; k++) {
        final a = k * math.pi / 8 + math.pi / 8;
        final rr = k.isEven ? cell * 0.36 : cell * 0.24;
        final pt = ctr + Offset(math.cos(a), math.sin(a)) * rr;
        k == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
      }
      c.drawPath(star..close(), p);
    }
  }
}

/// Kalın 3B taş: yeşim taban, altın derz, fildişi yan, üst yüz.
void _tile(Canvas c, Rect top, double depth, {required bool back, required double angle}) {
  c.save();
  c.translate(top.center.dx, top.center.dy);
  c.rotate(angle);
  c.translate(-top.center.dx, -top.center.dy);
  final rad = Radius.circular(top.width * 0.13);
  final rr = RRect.fromRectAndRadius(top, rad);
  // gölge
  c.drawRRect(rr.shift(Offset(depth * 1.6, depth * 2.2)), Paint()
    ..color = const Color(0x77000000)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, depth * 1.4));
  // kalınlık katmanları
  const steps = 24;
  for (var k = steps; k >= 1; k--) {
    final t = k / steps;
    final Color col;
    if (t > 0.5) {
      col = Color.lerp(_jade, _jadeDeep, (t - 0.5) / 0.5)!;
    } else if (t > 0.42) {
      col = const Color(0xFFB08A45);
    } else {
      col = Color.lerp(const Color(0xFFDCCBA6), const Color(0xFFC2AE84), t / 0.42)!;
    }
    c.drawRRect(rr.shift(Offset(depth * t, depth * t)), Paint()..color = col);
  }
  if (back) {
    c.drawRRect(rr, Paint()
      ..shader = ui.Gradient.linear(top.topLeft, top.bottomRight, [_jadeLight, _jade, _jadeDeep], [0, 0.5, 1]));
    final gold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = top.width * 0.03
      ..color = _goldLight;
    c.drawRRect(rr.deflate(top.width * 0.1), gold);
    final ctr = top.center;
    final star = Path();
    for (var k = 0; k < 16; k++) {
      final a = k * math.pi / 8;
      final r = k.isEven ? top.width * 0.3 : top.width * 0.17;
      final pt = ctr + Offset(math.cos(a), math.sin(a)) * r;
      k == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
    }
    c.drawPath(star..close(), gold);
    c.drawCircle(ctr, top.width * 0.07, Paint()..color = _goldLight);
  } else {
    c.drawRRect(rr, Paint()
      ..shader = ui.Gradient.linear(top.topLeft, top.bottomRight, [_ivory, const Color(0xFFF7EEDB), _ivory2], [0, 0.55, 1]));
    c.drawRRect(rr.deflate(top.width * 0.015), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = top.width * 0.02
      ..shader = ui.Gradient.linear(top.topLeft, top.bottomRight, [const Color(0xEEFFFFFF), const Color(0x00FFFFFF)]));
    // Oyunun kendi "1 daire" rozeti (tile_art'taki yüz çizimi)
    paintFace(c, 0, top, false);
  }
  c.restore();
}

void _sparkle(Canvas c, Offset p, double r) {
  final path = Path()
    ..moveTo(p.dx, p.dy - r)
    ..quadraticBezierTo(p.dx, p.dy, p.dx + r, p.dy)
    ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + r)
    ..quadraticBezierTo(p.dx, p.dy, p.dx - r, p.dy)
    ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - r)
    ..close();
  c.drawCircle(p, r * 0.9, Paint()
    ..color = _goldLight.withValues(alpha: 0.35)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.5));
  c.drawPath(path, Paint()..color = _goldLight);
}

void _foreground(Canvas c, double s) {
  // Adaptif ikonun güvenli alanı: merkezdeki ~%66
  final w = s * 0.33, h = w * 1.3, d = w * 0.16;
  _tile(c, Rect.fromLTWH(s * 0.22, s * 0.2, w, h), d, back: true, angle: -0.2);
  _tile(c, Rect.fromLTWH(s * 0.43, s * 0.3, w, h), d, back: false, angle: 0.13);
  _sparkle(c, Offset(s * 0.8, s * 0.24), s * 0.045);
  _sparkle(c, Offset(s * 0.22, s * 0.78), s * 0.03);
  _sparkle(c, Offset(s * 0.74, s * 0.82), s * 0.022);
}

Future<void> _save(String path, double s, void Function(Canvas) paint) async {
  final rec = ui.PictureRecorder();
  paint(Canvas(rec));
  final img = await rec.endRecording().toImage(s.toInt(), s.toInt());
  final data = await img.toByteData(format: ui.ImageByteFormat.png);
  File(path).writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  test('ikonları üret', () async {
    await TestWidgetsFlutterBinding.ensureInitialized().runAsync(() async {
      const s = 1024.0;
      await _save('assets/icon/yesim_icon.png', s, (c) {
        _background(c, s);
        _foreground(c, s);
      });
      await _save('assets/icon/yesim_foreground.png', s, (c) => _foreground(c, s));
      await _save('assets/icon/yesim_background.png', s, (c) => _background(c, s));
    });
  });
}
