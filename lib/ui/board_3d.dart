import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:flutter/painting.dart';

import '../core/game.dart' show Special;
import 'board_controller.dart';
import 'tile_art.dart';

/// Taş kalınlığı (tahta birimi; taş genişliği 100).
const double kT = 40;

/// Perspektif kamera: tahta düzlemi (x, y) ve yükseklik (z).
/// Yaw: tahtanın dikey eksen etrafında dönüşü; pitch: masaya eğilme açısı.
class Cam3D {
  final double cx, cy, yaw, pitch, dist;
  double k = 1, sx0 = 0, sy0 = 0;
  final double _c, _s, _cp, _sp;

  Cam3D(this.cx, this.cy, this.yaw, this.pitch, this.dist)
      : _c = math.cos(yaw),
        _s = math.sin(yaw),
        _cp = math.cos(pitch),
        _sp = math.sin(pitch);

  /// Ekran konumu ve derinlik (büyük = kameraya yakın).
  (Offset, double) project(double x, double y, double z) {
    final dx = x - cx, dy = y - cy;
    final xr = _c * dx - _s * dy;
    final yr = _s * dx + _c * dy;
    final v = yr * _cp - z * _sp;
    final d = yr * _sp + z * _cp;
    final w = 1 - d / dist;
    return (Offset(sx0 + k * xr / w, sy0 + k * v / w), d);
  }

  /// Dünya normali (nx, ny, 0) kameraya bakıyor mu? (yan yüzler için)
  bool facing(double nx, double ny) => (_s * nx + _c * ny) * _sp > 0.002;

  /// Yan yüz aydınlığı: sol-üst ışık.
  double shade(double nx, double ny) {
    final nu = _c * nx - _s * ny;
    final nv = (_s * nx + _c * ny) * _cp;
    return (0.84 + 0.2 * (-nu * 0.55 - nv * 0.8)).clamp(0.55, 1.05);
  }

  /// z = [z0] düzlemini ekrana taşıyan 4x4 matris (sütun öncelikli);
  /// efektleri (parçacık, yay, yazı) tahta koordinatında çizmek için.
  Float64List planeMatrix(double z0) {
    // çıktı = k*(xr, v) + s0*w ; w = 1 - d/dist
    final a = [_c, -_s]; // xr = a·(dx,dy)
    final b = [_s * _cp, _c * _cp]; // v = b·(dx,dy) - z sp
    final e = [_s * _sp, _c * _sp]; // d = e·(dx,dy) + z cp
    // w = 1 - (e·(dx,dy) + z0 cp)/dist ; dx = x - cx
    final wx = -e[0] / dist, wy = -e[1] / dist;
    final w0 = 1 - (-(e[0] * cx) - (e[1] * cy) + z0 * _cp) / dist;
    final ux = k * a[0] + sx0 * wx, uy = k * a[1] + sx0 * wy;
    final u0 = k * (-a[0] * cx - a[1] * cy) + sx0 * w0;
    final vx = k * b[0] + sy0 * wx, vy = k * b[1] + sy0 * wy;
    final v0 = k * (-b[0] * cx - b[1] * cy - z0 * _sp) + sy0 * w0;
    return Float64List.fromList([
      ux, vx, 0, wx, //
      uy, vy, 0, wy, //
      0, 0, 1, 0, //
      u0, v0, 0, w0,
    ]);
  }
}

class _Box {
  final int slot;
  final double x0, y0, x1, y1, zb, alpha;
  final bool back;
  final double depth;
  _Box(this.slot, this.x0, this.y0, this.x1, this.y1, this.zb, this.alpha, this.back, this.depth);
}

/// Kamerayı kur ve tahtayı ekrana sığdır.
Cam3D buildCam(BoardController c, Size size) {
  final slots = c.geo.layout.slots;
  var minX = double.infinity, minY = double.infinity, maxX = -double.infinity, maxY = -double.infinity;
  var maxZ = 0;
  for (final s in slots) {
    minX = math.min(minX, s.x * kW / 2);
    minY = math.min(minY, s.y * kH / 2);
    maxX = math.max(maxX, s.x * kW / 2 + kW);
    maxY = math.max(maxY, s.y * kH / 2 + kH);
    maxZ = math.max(maxZ, s.z);
  }
  final span = math.max(maxX - minX, maxY - minY);
  final cam = Cam3D((minX + maxX) / 2, (minY + maxY) / 2, c.yaw, c.pitch, span * 2.4);
  // Sığdırma: taşlar ve altlık (46 birim pay) köşelerinin izdüşümü
  var bx0 = double.infinity, by0 = double.infinity, bx1 = -double.infinity, by1 = -double.infinity;
  for (final x in [minX - 46, maxX + 46]) {
    for (final y in [minY - 46, maxY + 46]) {
      for (final z in [0.0, (maxZ + 1) * kT]) {
        final (p, _) = cam.project(x, y, z);
        bx0 = math.min(bx0, p.dx);
        by0 = math.min(by0, p.dy);
        bx1 = math.max(bx1, p.dx);
        by1 = math.max(by1, p.dy);
      }
    }
  }
  final pad = boardFitPadding(size, large: c.largeTiles);
  final fit = math.min(
    (size.width - 2 * pad) / (bx1 - bx0),
    (size.height - 2 * pad) / (by1 - by0),
  );
  cam.k = math.min(fit, maxAutoFitScale(size, large: c.largeTiles)) * c.userZoom;
  cam.sx0 = size.width / 2 - cam.k * (bx0 + bx1) / 2 - c.userPan.dx * cam.k;
  cam.sy0 = size.height / 2 - cam.k * (by0 + by1) / 2 - c.userPan.dy * cam.k;
  return cam;
}

/// 3B taşları çizer; dokunma için üst yüz dörtgenlerini denetleyiciye yazar.
void paint3d(Canvas canvas, Size size, BoardController c, TileArt a, double dim, double pulse, Cam3D cam) {
  final board = c.board;
  final slots = c.geo.layout.slots;
  final pal = a.palette;
  final boxes = <_Box>[];
  final center = Offset(cam.cx, cam.cy);

  for (var i = 0; i < slots.length; i++) {
    if (!board.present[i]) continue;
    final v = c.vis[i];
    if (v.appear <= 0 || v.hidden) continue;
    final s = slots[i];
    var x = s.x * kW / 2, y = s.y * kH / 2;
    var zb = s.z * kT;
    var alpha = 1.0;
    var back = c.isHiddenMystery(i);
    var sc = 1.0;
    if (v.appear < 1) {
      final land = (v.appear / 0.55).clamp(0.0, 1.0);
      zb += (1 - Curves.easeOutBack.transform(land)) * 380;
      alpha = Curves.easeOut.transform(land);
      if (v.appear < 0.78) back = true;
    }
    if (c.shuffleT >= 0) {
      final h = ((i * 2654435761) & 0xFFFF) / 0xFFFF;
      final g = center - const Offset(kW / 2, kH / 2) +
          Offset(math.cos(h * 6.28 + c.shuffleT * 6), math.sin(h * 6.28 + c.shuffleT * 6)) * kW * 0.7;
      final from = Offset(x, y);
      final pnt = c.shuffleT < 0.42
          ? Offset.lerp(from, g, Curves.easeInCubic.transform(c.shuffleT / 0.42))!
          : Offset.lerp(g, from, Curves.easeOutBack.transform((c.shuffleT - 0.42) / 0.58))!;
      x = pnt.dx;
      y = pnt.dy;
      zb += math.sin(c.shuffleT * math.pi) * 160;
    }
    if (v.pop > 0 && v.pop <= BoardController.popDur) {
      final k = 1 - v.pop / BoardController.popDur;
      zb += math.sin(k * math.pi) * 26 * (1 - k);
      sc *= 1 + 0.08 * math.sin(k * math.pi * 2.2) * math.pow(1 - k, 1.6);
    }
    if (v.hint) zb += (math.sin((c.time - c.hintStart) * 7)).abs() * 34;
    zb += v.lift * 26;
    if (v.shake > 0) x += math.sin(v.shake * 70) * 5 * (v.shake / 0.26);
    final cxT = x + kW / 2, cyT = y + kH / 2;
    final hw = kW / 2 * sc, hh = kH / 2 * sc;
    final (_, depth) = cam.project(cxT, cyT, zb + kT / 2);
    boxes.add(_Box(i, cxT - hw, cyT - hh, cxT + hw, cyT + hh, zb, alpha, back, depth));
  }

  // Uçan taşlar da kutu olarak, yüksekte
  for (final f in c.flyers) {
    final (pos, sc, al) = c.flyerState(f);
    final cxT = pos.dx + kW / 2, cyT = pos.dy + kH / 2;
    final hw = kW / 2 * sc, hh = kH / 2 * sc;
    final zb = 4 * kT + 60;
    final (_, depth) = cam.project(cxT, cyT, zb);
    boxes.add(_Box(-1 - c.flyers.indexOf(f), cxT - hw, cyT - hh, cxT + hw, cyT + hh, zb, al, false, depth + 1e6));
  }

  boxes.sort((p, q) => p.depth.compareTo(q.depth));

  // Masa altlığı ve yumuşak gölgeler
  _paintMat(canvas, c, cam);
  final shadowPath = Path();
  for (final b in boxes) {
    if (b.slot < 0) continue;
    final off = 9.0 + b.zb * 0.12;
    shadowPath.addPolygon([for (final q in _outline(b, grow: 3)) cam.project(q.dx + off, q.dy + off * 1.25, 0).$1], true);
  }
  canvas.drawPath(shadowPath, Paint()
    ..color = const Color(0x55000000)
    ..maskFilter = MaskFilter.blur(BlurStyle.normal, math.max(2, cam.k * 9)));

  final quads = <int, List<Offset>>{};
  final order = <int>[];
  final fill = Paint();
  for (final b in boxes) {
    final zt = b.zb + kT;
    final ol = _outline(b);
    List<Offset> at(double z) => [for (final q in ol) cam.project(q.dx, q.dy, z).$1];
    Color shaded(Color col, double sh) => Color.from(
          alpha: b.alpha,
          red: (col.r * sh).clamp(0.0, 1.0),
          green: (col.g * sh).clamp(0.0, 1.0),
          blue: (col.b * sh).clamp(0.0, 1.0),
        );
    // Yan bantlar: yeşim taban, altın derz, fildişi gövde (yuvarlak köşeli prizma)
    final zs = [b.zb, b.zb + kT * 0.36, b.zb + kT * 0.44, zt];
    final cols = [pal.jade, pal.seam, pal.ivorySide];
    final rings = [for (final z in zs) at(z)];
    for (var k = 0; k < 3; k++) {
      final hull = _hull([...rings[k], ...rings[k + 1]]);
      canvas.drawPath(Path()..addPolygon(hull, true), fill..color = shaded(cols[k], 0.9));
      // Kenar boyunca ışık-gölge: her dilim kendi yönüne göre tonlanır
      for (var j = 0; j < ol.length; j++) {
        final j2 = (j + 1) % ol.length;
        final ex = ol[j2].dx - ol[j].dx, ey = ol[j2].dy - ol[j].dy;
        final len = math.sqrt(ex * ex + ey * ey);
        if (len < 1e-6) continue;
        final nx = ey / len, ny = -ex / len; // dışa dönük normal (saat yönü sıralı)
        if (!cam.facing(nx, ny)) continue;
        final sh = cam.shade(nx, ny);
        canvas.drawPath(
            Path()..addPolygon([rings[k][j], rings[k][j2], rings[k + 1][j2], rings[k + 1][j]], true),
            fill..color = shaded(cols[k], sh));
      }
    }
    // Derz üstünde ince parlak çizgi
    canvas.drawPath(Path()..addPolygon(rings[2], true), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, cam.k * 0.8)
      ..color = Color.fromRGBO(255, 240, 200, 0.35 * b.alpha));

    // Üst yüz: yuvarlak köşeli fildişi + dokulu yüz + pah ve parlama
    final topRound = rings[3];
    final topPath = Path()..addPolygon(topRound, true);
    canvas.drawPath(topPath, Paint()..color = pal.ivoryMid.withValues(alpha: b.alpha));
    final top = [
      cam.project(b.x0, b.y0, zt).$1,
      cam.project(b.x1, b.y0, zt).$1,
      cam.project(b.x1, b.y1, zt).$1,
      cam.project(b.x0, b.y1, zt).$1,
    ];
    final int face0;
    if (b.slot >= 0) {
      face0 = c.shownFaces[b.slot];
    } else {
      face0 = c.flyers[-1 - b.slot].face;
    }
    final img = b.back ? a.back : a.face(face0);
    final w = img.width.toDouble(), h = img.height.toDouble();
    final verts = ui.Vertices(ui.VertexMode.triangles, top,
        textureCoordinates: [Offset.zero, Offset(w, 0), Offset(w, h), Offset(0, h)], indices: [0, 1, 2, 0, 2, 3]);
    canvas.save();
    canvas.clipPath(topPath);
    canvas.drawVertices(
        verts,
        BlendMode.srcOver,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..color = Color.fromRGBO(255, 255, 255, b.alpha)
          ..shader = ui.ImageShader(img, TileMode.clamp, TileMode.clamp, Float64List.fromList(_identity)));
    // Sol üstten vuran ışık parlaması
    canvas.drawPath(topPath, Paint()
      ..shader = ui.Gradient.linear(top[0], Offset.lerp(top[0], top[2], 0.6)!,
          [Color.fromRGBO(255, 255, 255, 0.28 * b.alpha), const Color(0x00FFFFFF)]));
    canvas.restore();
    verts.dispose();
    // Pah: dış kenarda açık çizgi
    canvas.drawPath(topPath, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, cam.k * 1.4)
      ..color = Color.fromRGBO(255, 255, 255, 0.55 * b.alpha));

    if (b.slot < 0) continue;
    final i = b.slot;
    quads[i] = top;
    order.add(i);
    final v = c.vis[i];
    final free = board.isFree(i);
    if (!free && dim > 0 && !b.back) {
      canvas.drawPath(topPath, Paint()..color = Color.fromRGBO(18, 28, 38, dim * b.alpha));
      canvas.drawPath(topPath, Paint()..color = Color.fromRGBO(125, 134, 142, dim * 0.28 * b.alpha));
    } else if (free && !b.back) {
      canvas.drawPath(topPath, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, cam.k * 1.8)
        ..color = Color.fromRGBO(255, 255, 248, 0.75 * b.alpha));
    }
    final sp = c.game.specialOf(i);
    if (!b.back && board.ice.contains(i) && board.isFrozen(i)) {
      canvas.drawPath(topPath, Paint()..color = const Color(0x8CD6E9FA));
      canvas.drawPath(topPath, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xCCFFFFFF));
    }
    if (!b.back && board.locks.contains(i) && board.isLocked(i)) {
      canvas.drawPath(topPath, Paint()..color = const Color(0x9916233A));
      _lockGlyph(canvas, _centroid(top), _edge(top) * 0.35);
    }
    if (!b.back && (sp == Special.gold || sp == Special.key)) {
      canvas.drawPath(topPath, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..color = const Color(0xFFFFC94A));
    }
    if (!b.back && sp == Special.gift) {
      final p = Offset.lerp(top[1], top[3], 0.18)!;
      canvas.drawCircle(p, _edge(top) * 0.09, Paint()..color = const Color(0xFFE53935));
      canvas.drawCircle(p, _edge(top) * 0.04, Paint()..color = const Color(0xFFFFD54F));
    }
    if (c.game.selected == i) {
      canvas.drawPath(topPath, Paint()..color = Color.fromRGBO(255, 213, 79, (0.18 + 0.08 * pulse) * b.alpha));
      _glowPath(canvas, topPath, const Color(0xFFFFD54F), 0.75 + 0.25 * pulse);
      final center = _centroid(top);
      paintSelectionCorners(
        canvas,
        [for (final corner in top) Offset.lerp(corner, center, 0.12)!],
        math.max(1.4, cam.k * 4),
      );
    } else if (v.hint) {
      canvas.drawPath(topPath, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.4, cam.k * 4)
        ..color = const Color(0xFF66DDB1));
    } else if (c.hovered == i) {
      canvas.drawPath(topPath, Paint()..color = const Color(0x18FFFFFF));
    }
    final lc = c.lantern[i];
    if (lc != null) _glowPath(canvas, topPath, lc, 0.8);
    if (v.flash > 0) {
      _glowPath(canvas, topPath, const Color(0xFFFF8F00), (math.sin(v.flash * 20) * 0.5 + 0.5) * (v.flash / 0.9));
    }
  }
  c.quads3d = quads;
  c.order3d = order;
}

void paintSelectionCorners(Canvas canvas, List<Offset> corners, double width) {
  final path = Path();
  for (var i = 0; i < corners.length; i++) {
    final corner = corners[i];
    final start = Offset.lerp(corner, corners[(i + 3) % 4], 0.18)!;
    final end = Offset.lerp(corner, corners[(i + 1) % 4], 0.18)!;
    path.moveTo(start.dx, start.dy);
    path.lineTo(corner.dx, corner.dy);
    path.lineTo(end.dx, end.dy);
  }
  final stroke = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  canvas.drawPath(path, stroke..strokeWidth = width * 1.7..color = const Color(0xFF73511D));
  canvas.drawPath(path, stroke..strokeWidth = width..color = const Color(0xFFFFDD7E));
}

/// Taşın yuvarlak köşeli taban çizgisi (saat yönünde), tahta biriminde.
List<Offset> _outline(_Box b, {double grow = 0}) {
  const r = 14.0, seg = 4;
  final x0 = b.x0 - grow, y0 = b.y0 - grow, x1 = b.x1 + grow, y1 = b.y1 + grow;
  final pts = <Offset>[];
  void corner(double cx, double cy, double a0) {
    for (var k = 0; k <= seg; k++) {
      final a = a0 + k * (math.pi / 2) / seg;
      pts.add(Offset(cx + math.cos(a) * r, cy + math.sin(a) * r));
    }
  }
  corner(x1 - r, y0 + r, -math.pi / 2); // sağ üst
  corner(x1 - r, y1 - r, 0); // sağ alt
  corner(x0 + r, y1 - r, math.pi / 2); // sol alt
  corner(x0 + r, y0 + r, math.pi); // sol üst
  return pts;
}

/// Dışbükey zarf (monoton zincir).
List<Offset> _hull(List<Offset> pts) {
  final p = [...pts]..sort((a, b) => a.dx != b.dx ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy));
  double cross(Offset o, Offset a, Offset b) => (a.dx - o.dx) * (b.dy - o.dy) - (a.dy - o.dy) * (b.dx - o.dx);
  final lower = <Offset>[], upper = <Offset>[];
  for (final q in p) {
    while (lower.length >= 2 && cross(lower[lower.length - 2], lower.last, q) <= 0) {
      lower.removeLast();
    }
    lower.add(q);
  }
  for (final q in p.reversed) {
    while (upper.length >= 2 && cross(upper[upper.length - 2], upper.last, q) <= 0) {
      upper.removeLast();
    }
    upper.add(q);
  }
  return [...lower.sublist(0, lower.length - 1), ...upper.sublist(0, upper.length - 1)];
}

/// Tahtanın altında kalın, altın kenarlı keçe altlık.
void _paintMat(Canvas canvas, BoardController c, Cam3D cam) {
  final slots = c.geo.layout.slots;
  var minX = double.infinity, minY = double.infinity, maxX = -double.infinity, maxY = -double.infinity;
  for (final s in slots) {
    minX = math.min(minX, s.x * kW / 2);
    minY = math.min(minY, s.y * kH / 2);
    maxX = math.max(maxX, s.x * kW / 2 + kW);
    maxY = math.max(maxY, s.y * kH / 2 + kH);
  }
  const m = 46.0, r = 40.0, seg = 6;
  final x0 = minX - m, y0 = minY - m, x1 = maxX + m, y1 = maxY + m;
  final ol = <Offset>[];
  void corner(double cx, double cy, double a0) {
    for (var k = 0; k <= seg; k++) {
      final a = a0 + k * (math.pi / 2) / seg;
      ol.add(Offset(cx + math.cos(a) * r, cy + math.sin(a) * r));
    }
  }
  corner(x1 - r, y0 + r, -math.pi / 2);
  corner(x1 - r, y1 - r, 0);
  corner(x0 + r, y1 - r, math.pi / 2);
  corner(x0 + r, y0 + r, math.pi);
  List<Offset> at(double z) => [for (final q in ol) cam.project(q.dx, q.dy, z).$1];
  final top = at(0), bottom = at(-22);
  canvas.drawPath(Path()..addPolygon(_hull([...bottom, ...top]), true), Paint()..color = const Color(0xFF3A2614));
  canvas.drawPath(Path()..addPolygon(top, true), Paint()..color = const Color(0xE60B2A23));
  canvas.drawPath(Path()..addPolygon(top, true), Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(1.2, cam.k * 3)
    ..color = const Color(0xFFB8862E));
  final inner = [for (final q in ol) cam.project(q.dx + (q.dx < (x0 + x1) / 2 ? 14 : -14), q.dy + (q.dy < (y0 + y1) / 2 ? 14 : -14), 0).$1];
  canvas.drawPath(Path()..addPolygon(inner, true), Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = math.max(0.6, cam.k * 1)
    ..color = const Color(0x66FFD98A));
}

const _identity = <double>[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];

Offset _centroid(List<Offset> q) => (q[0] + q[1] + q[2] + q[3]) / 4;
double _edge(List<Offset> q) => (q[1] - q[0]).distance;

void _glowPath(Canvas canvas, Path p, Color col, double k) {
  canvas.drawPath(p, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 9
    ..color = col.withValues(alpha: 0.35 * k)
    ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
  canvas.drawPath(p, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.5
    ..color = col.withValues(alpha: k));
}

void _lockGlyph(Canvas canvas, Offset c, double s) {
  canvas.drawArc(Rect.fromCenter(center: c + Offset(0, -s * 0.35), width: s * 0.75, height: s * 0.8), math.pi, math.pi, false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.14
        ..color = const Color(0xFFE2A93B));
  canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: c + Offset(0, s * 0.2), width: s, height: s * 0.75), Radius.circular(s * 0.14)),
      Paint()..color = const Color(0xFFE2A93B));
  canvas.drawCircle(c + Offset(0, s * 0.15), s * 0.11, Paint()..color = const Color(0xFF5A3A00));
}

bool _inQuad(List<Offset> q, Offset p) {
  var sign = 0;
  for (var k = 0; k < 4; k++) {
    final a = q[k], b = q[(k + 1) % 4];
    final cr = (b.dx - a.dx) * (p.dy - a.dy) - (b.dy - a.dy) * (p.dx - a.dx);
    final sg = cr > 0 ? 1 : (cr < 0 ? -1 : 0);
    if (sg == 0) continue;
    if (sign == 0) {
      sign = sg;
    } else if (sg != sign) {
      return false;
    }
  }
  return true;
}

/// 3B dokunma: öndeki taştan geriye doğru üst yüz dörtgenleri; serbest değilse
/// 24 px içindeki en yakın serbest taş.
int? hitTest3d(BoardController c, Offset p) {
  int? direct;
  for (final i in c.order3d.reversed) {
    final q = c.quads3d[i];
    if (q != null && _inQuad(q, p)) {
      direct = i;
      break;
    }
  }
  if (direct != null && c.board.isFree(direct)) return direct;
  int? best;
  var bestD = 26.0;
  for (final i in c.order3d) {
    if (!c.board.isFree(i)) continue;
    final q = c.quads3d[i]!;
    final d = (_centroid(q) - p).distance - _edge(q) * 0.5;
    if (d < bestD) {
      bestD = d;
      best = i;
    }
  }
  return best ?? direct;
}
