import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Çini albümü sayfaları: tamamen özgün, vektörel desenler.
class AlbumPage {
  final String name, subtitle;
  const AlbumPage(this.name, this.subtitle);
}

const albumPages = [
  AlbumPage('Lale Çinisi', 'Kobalt çerçevede kırmızı lale'),
  AlbumPage('Sekiz Köşeli Yıldız', 'Birbirine geçen geometri'),
  AlbumPage('Nar Dalı', 'Bereketin simgesi'),
  AlbumPage('Selvi', 'Dimdik ve sonsuz'),
  AlbumPage('Hatayi Gülü', 'Katman katman açan çiçek'),
  AlbumPage('Dalga ve Balık', 'Denizin ritmi'),
  AlbumPage('Güneş Kursu', 'Işığın dairesi'),
  AlbumPage('Bulut ve İnci', 'Üç inci, iki bulut'),
];

const piecesPerPage = 9;

// Çini paleti (oyunun ana paletiyle uyumlu)
const _ivory = Color(0xFFFBF6E9);
const _cobalt = Color(0xFF233F7A);
const _cobaltLight = Color(0xFF4F72B8);
const _turq = Color(0xFF1F8A86);
const _red = Color(0xFFB3362C);
const _jade = Color(0xFF1F7A5A);
const _gold = Color(0xFFD4A03A);
const _ink = Color(0xFF16233A);

Paint _fill(Color c) => Paint()..color = c;
Paint _stroke(Color c, double w) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = c;

/// [page] numaralı çiniyi [size] karesine çizer.
void paintAlbumArt(Canvas c, Size size, int page) {
  final s = size.width;
  final r = Offset.zero & size;
  c.drawRect(r, _fill(_ivory));
  // Ortak çerçeve: kobalt bant + içte altın çizgi + bant üzerinde inci dizisi
  c.drawRect(r.deflate(s * 0.02), _stroke(_cobalt, s * 0.05));
  c.drawRect(r.deflate(s * 0.075), _stroke(_gold, s * 0.008));
  for (var k = 0; k < 24; k++) {
    final t = k / 24;
    for (final p in [
      Offset(s * (0.05 + 0.9 * t), s * 0.045),
      Offset(s * (0.05 + 0.9 * t), s * 0.955),
      Offset(s * 0.045, s * (0.05 + 0.9 * t)),
      Offset(s * 0.955, s * (0.05 + 0.9 * t)),
    ]) {
      c.drawCircle(p, s * 0.008, _fill(_ivory));
    }
  }
  final inner = r.deflate(s * 0.09);
  c.save();
  c.clipRect(inner);
  switch (page % albumPages.length) {
    case 0:
      _tulip(c, inner);
    case 1:
      _star(c, inner);
    case 2:
      _pomegranate(c, inner);
    case 3:
      _cypress(c, inner);
    case 4:
      _rosette(c, inner);
    case 5:
      _waves(c, inner);
    case 6:
      _sun(c, inner);
    default:
      _clouds(c, inner);
  }
  c.restore();
}

void _leaf(Canvas c, Offset base, double len, double angle, double width, Color col) {
  c.save();
  c.translate(base.dx, base.dy);
  c.rotate(angle);
  final p = Path()
    ..moveTo(0, 0)
    ..quadraticBezierTo(width, -len * 0.5, 0, -len)
    ..quadraticBezierTo(-width, -len * 0.5, 0, 0);
  c.drawPath(p, _fill(col));
  c.drawLine(Offset.zero, Offset(0, -len * 0.92), _stroke(_ivory.withValues(alpha: 0.6), width * 0.12));
  c.restore();
}

void _tulipHead(Canvas c, Offset base, double h, Color col) {
  final w = h * 0.55;
  final p = Path()
    ..moveTo(base.dx, base.dy)
    ..cubicTo(base.dx - w * 1.1, base.dy - h * 0.2, base.dx - w * 0.9, base.dy - h * 0.8, base.dx - w * 0.35, base.dy - h)
    ..lineTo(base.dx - w * 0.15, base.dy - h * 0.55)
    ..lineTo(base.dx, base.dy - h * 1.05)
    ..lineTo(base.dx + w * 0.15, base.dy - h * 0.55)
    ..lineTo(base.dx + w * 0.35, base.dy - h)
    ..cubicTo(base.dx + w * 0.9, base.dy - h * 0.8, base.dx + w * 1.1, base.dy - h * 0.2, base.dx, base.dy)
    ..close();
  c.drawPath(p, _fill(col));
  c.drawPath(p, _stroke(_ink.withValues(alpha: 0.5), h * 0.02));
}

void _tulip(Canvas c, Rect r) {
  final cx = r.center.dx, w = r.width;
  // Gövde ve yapraklar
  c.drawLine(Offset(cx, r.bottom), Offset(cx, r.top + w * 0.32), _stroke(_jade, w * 0.03));
  _leaf(c, Offset(cx, r.bottom - w * 0.05), w * 0.42, -0.55, w * 0.08, _jade);
  _leaf(c, Offset(cx, r.bottom - w * 0.1), w * 0.38, 0.6, w * 0.07, _turq);
  _tulipHead(c, Offset(cx, r.top + w * 0.36), w * 0.3, _red);
  // Yan küçük laleler
  for (final sg in [-1.0, 1.0]) {
    final bx = cx + sg * w * 0.3;
    c.drawLine(Offset(bx, r.bottom), Offset(bx, r.top + w * 0.58), _stroke(_jade, w * 0.018));
    _tulipHead(c, Offset(bx, r.top + w * 0.6), w * 0.17, _cobalt);
  }
  // Köşe noktaları
  for (final o in [r.topLeft, r.topRight]) {
    final d = Offset(o.dx < cx ? 1 : -1, 1) * w * 0.1;
    c.drawCircle(o + d, w * 0.03, _fill(_gold));
  }
}

Path _starPath(Offset ctr, double rOut, double rIn, int points, double rot) {
  final p = Path();
  for (var k = 0; k < points * 2; k++) {
    final a = rot + k * math.pi / points;
    final rr = k.isEven ? rOut : rIn;
    final pt = ctr + Offset(math.cos(a), math.sin(a)) * rr;
    k == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
  }
  return p..close();
}

void _star(Canvas c, Rect r) {
  final w = r.width;
  final ctr = r.center;
  // Arka kafes
  for (var y = r.top; y <= r.bottom + w * 0.25; y += w / 4) {
    for (var x = r.left; x <= r.right + w * 0.25; x += w / 4) {
      c.drawPath(_starPath(Offset(x, y), w * 0.07, w * 0.04, 8, math.pi / 8), _fill(_cobaltLight.withValues(alpha: 0.35)));
    }
  }
  c.drawPath(_starPath(ctr, w * 0.44, w * 0.3, 8, math.pi / 8), _fill(_cobalt));
  c.drawPath(_starPath(ctr, w * 0.44, w * 0.3, 8, math.pi / 8), _stroke(_gold, w * 0.012));
  c.drawPath(_starPath(ctr, w * 0.3, w * 0.2, 8, 0), _fill(_turq));
  c.drawPath(_starPath(ctr, w * 0.3, w * 0.2, 8, 0), _stroke(_gold, w * 0.01));
  c.drawCircle(ctr, w * 0.12, _fill(_ivory));
  c.drawPath(_starPath(ctr, w * 0.1, w * 0.05, 8, math.pi / 8), _fill(_red));
  // Geçmeli çizgiler
  for (var k = 0; k < 8; k++) {
    final a = k * math.pi / 4;
    c.drawLine(ctr + Offset(math.cos(a), math.sin(a)) * w * 0.3, ctr + Offset(math.cos(a), math.sin(a)) * w * 0.7,
        _stroke(_gold, w * 0.01));
  }
}

void _pomegranate(Canvas c, Rect r) {
  final w = r.width;
  // Dal
  final branch = Path()
    ..moveTo(r.left + w * 0.1, r.bottom - w * 0.1)
    ..cubicTo(r.left + w * 0.35, r.center.dy, r.right - w * 0.4, r.center.dy + w * 0.1, r.right - w * 0.1, r.top + w * 0.15);
  c.drawPath(branch, _stroke(_ink.withValues(alpha: 0.7), w * 0.025));
  for (var k = 0; k < 7; k++) {
    final t = 0.12 + k * 0.12;
    final m = branch.computeMetrics().first;
    final tan = m.getTangentForOffset(m.length * t)!;
    _leaf(c, tan.position, w * 0.16, (k.isEven ? -1 : 1) * 0.9 + tan.angle, w * 0.04, k.isEven ? _jade : _turq);
  }
  for (final (dx, dy, rad) in [(0.32, 0.55, 0.15), (0.66, 0.38, 0.12), (0.5, 0.8, 0.09)]) {
    final p = Offset(r.left + w * dx, r.top + w * dy);
    c.drawCircle(p, w * rad, _fill(_red));
    c.drawCircle(p, w * rad, _stroke(_ink.withValues(alpha: 0.5), w * 0.008));
    // Taç
    final crown = Path()
      ..moveTo(p.dx - w * rad * 0.35, p.dy - w * rad * 0.9)
      ..lineTo(p.dx - w * rad * 0.2, p.dy - w * rad * 1.3)
      ..lineTo(p.dx, p.dy - w * rad * 1.0)
      ..lineTo(p.dx + w * rad * 0.2, p.dy - w * rad * 1.3)
      ..lineTo(p.dx + w * rad * 0.35, p.dy - w * rad * 0.9)
      ..close();
    c.drawPath(crown, _fill(_gold));
    // Taneler
    for (var k = 0; k < 7; k++) {
      final a = k / 7 * math.pi * 2;
      c.drawCircle(p + Offset(math.cos(a), math.sin(a)) * w * rad * 0.5, w * rad * 0.13, _fill(_ivory.withValues(alpha: 0.85)));
    }
  }
}

void _cypress(Canvas c, Rect r) {
  final w = r.width, cx = r.center.dx;
  final tree = Path()
    ..moveTo(cx, r.top + w * 0.05)
    ..cubicTo(cx + w * 0.2, r.top + w * 0.35, cx + w * 0.2, r.bottom - w * 0.25, cx + w * 0.05, r.bottom - w * 0.1)
    ..lineTo(cx - w * 0.05, r.bottom - w * 0.1)
    ..cubicTo(cx - w * 0.2, r.bottom - w * 0.25, cx - w * 0.2, r.top + w * 0.35, cx, r.top + w * 0.05)
    ..close();
  c.drawPath(tree, _fill(_jade));
  for (var k = 0; k < 9; k++) {
    final y = r.top + w * (0.15 + k * 0.08);
    final half = w * (0.04 + math.sin(k / 8 * math.pi) * 0.1);
    c.drawLine(Offset(cx - half, y + w * 0.03), Offset(cx, y), _stroke(_turq, w * 0.012));
    c.drawLine(Offset(cx + half, y + w * 0.03), Offset(cx, y), _stroke(_turq, w * 0.012));
  }
  c.drawRect(Rect.fromCenter(center: Offset(cx, r.bottom - w * 0.05), width: w * 0.05, height: w * 0.1), _fill(_ink));
  for (final sg in [-1.0, 1.0]) {
    for (var k = 0; k < 3; k++) {
      final p = Offset(cx + sg * w * 0.33, r.top + w * (0.25 + k * 0.25));
      for (var j = 0; j < 6; j++) {
        final a = j * math.pi / 3;
        c.drawCircle(p + Offset(math.cos(a), math.sin(a)) * w * 0.035, w * 0.03, _fill(k == 1 ? _red : _cobalt));
      }
      c.drawCircle(p, w * 0.025, _fill(_gold));
    }
  }
}

void _rosette(Canvas c, Rect r) {
  final w = r.width, ctr = r.center;
  for (final (n, rad, col, rot) in [
    (12, 0.42, _cobalt, 0.0),
    (12, 0.34, _turq, math.pi / 12),
    (8, 0.25, _red, 0.0),
    (8, 0.16, _gold, math.pi / 8),
  ]) {
    for (var k = 0; k < n; k++) {
      final a = rot + k * 2 * math.pi / n;
      c.save();
      c.translate(ctr.dx, ctr.dy);
      c.rotate(a);
      final petal = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(w * rad * 0.35, -w * rad * 0.5, 0, -w * rad)
        ..quadraticBezierTo(-w * rad * 0.35, -w * rad * 0.5, 0, 0);
      c.drawPath(petal, _fill(col));
      c.drawPath(petal, _stroke(_ivory.withValues(alpha: 0.6), w * 0.004));
      c.restore();
    }
  }
  c.drawCircle(ctr, w * 0.06, _fill(_ivory));
  c.drawCircle(ctr, w * 0.035, _fill(_red));
}

void _waves(Canvas c, Rect r) {
  final w = r.width;
  for (var row = 0; row < 6; row++) {
    final y = r.top + w * (0.45 + row * 0.1);
    final p = Path()..moveTo(r.left, y);
    for (var x = r.left; x <= r.right + w * 0.1; x += w * 0.1) {
      p.quadraticBezierTo(x + w * 0.05, y - w * 0.06, x + w * 0.1, y);
    }
    c.drawPath(p, _stroke(row.isEven ? _cobalt : _turq, w * 0.018));
  }
  // Balıklar
  for (final (dx, dy, sc, flip) in [(0.3, 0.25, 1.0, false), (0.7, 0.35, 0.75, true)]) {
    c.save();
    c.translate(r.left + w * dx, r.top + w * dy);
    c.scale(flip ? -sc : sc, sc);
    final body = Path()
      ..moveTo(-w * 0.15, 0)
      ..quadraticBezierTo(0, -w * 0.09, w * 0.12, 0)
      ..quadraticBezierTo(0, w * 0.09, -w * 0.15, 0)
      ..close();
    c.drawPath(body, _fill(_red));
    final tail = Path()
      ..moveTo(-w * 0.13, 0)
      ..lineTo(-w * 0.22, -w * 0.06)
      ..lineTo(-w * 0.22, w * 0.06)
      ..close();
    c.drawPath(tail, _fill(_gold));
    c.drawCircle(Offset(w * 0.06, -w * 0.015), w * 0.012, _fill(_ivory));
    for (var k = 0; k < 3; k++) {
      c.drawArc(Rect.fromCircle(center: Offset(-w * 0.02 * k, 0), radius: w * 0.04), -0.8, 1.6, false,
          _stroke(_gold, w * 0.006));
    }
    c.restore();
  }
}

void _sun(Canvas c, Rect r) {
  final w = r.width, ctr = r.center;
  for (var k = 0; k < 24; k++) {
    final a = k * math.pi / 12;
    final len = k.isEven ? 0.44 : 0.34;
    final tri = Path()
      ..moveTo(ctr.dx + math.cos(a) * w * len, ctr.dy + math.sin(a) * w * len)
      ..lineTo(ctr.dx + math.cos(a + 0.12) * w * 0.2, ctr.dy + math.sin(a + 0.12) * w * 0.2)
      ..lineTo(ctr.dx + math.cos(a - 0.12) * w * 0.2, ctr.dy + math.sin(a - 0.12) * w * 0.2)
      ..close();
    c.drawPath(tri, _fill(k.isEven ? _gold : _red));
  }
  c.drawCircle(ctr, w * 0.21, _fill(_cobalt));
  c.drawCircle(ctr, w * 0.21, _stroke(_gold, w * 0.012));
  // Rumi kıvrımları
  for (var k = 0; k < 4; k++) {
    c.save();
    c.translate(ctr.dx, ctr.dy);
    c.rotate(k * math.pi / 2);
    final p = Path()
      ..moveTo(0, -w * 0.15)
      ..cubicTo(w * 0.1, -w * 0.12, w * 0.08, -w * 0.02, w * 0.02, -w * 0.04);
    c.drawPath(p, _stroke(_ivory, w * 0.015));
    c.restore();
  }
  c.drawCircle(ctr, w * 0.04, _fill(_gold));
}

void _clouds(Canvas c, Rect r) {
  final w = r.width;
  // Üç inci (üçgen düzen) tekrarları
  for (final (dx, dy) in [(0.25, 0.25), (0.75, 0.25), (0.5, 0.55), (0.25, 0.82), (0.75, 0.82)]) {
    final p = Offset(r.left + w * dx, r.top + w * dy);
    for (final o in [const Offset(0, -1), const Offset(-0.9, 0.6), const Offset(0.9, 0.6)]) {
      c.drawCircle(p + o * w * 0.05, w * 0.04, _fill(_red));
      c.drawCircle(p + o * w * 0.05, w * 0.04, _stroke(_gold, w * 0.006));
    }
  }
  // İki bulut bandı (dalgalı çift çizgi)
  for (final y0 in [0.4, 0.68]) {
    for (final off in [0.0, 0.03]) {
      final y = r.top + w * (y0 + off);
      final p = Path()..moveTo(r.left, y);
      for (var x = r.left; x <= r.right; x += w * 0.25) {
        p.cubicTo(x + w * 0.06, y - w * 0.06, x + w * 0.12, y + w * 0.06, x + w * 0.25, y);
      }
      c.drawPath(p, _stroke(off == 0 ? _cobalt : _turq, w * 0.016));
    }
  }
}
