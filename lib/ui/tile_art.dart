import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'package:material_ui/material_ui.dart' show Icons, IconData;

import '../core/tile.dart';

part 'tile_motifs.dart';

/// Taş ölçüleri (tahta uzayı birimi).
class TileMetrics {
  final double w, h, dx, dy;
  const TileMetrics(this.w, this.h, this.dy, [double? dx]) : dx = dx ?? 6.0;
  double get depth => dy;
  double get radius => w * 0.115;
}

/// Taş seti paleti. Her set gövde ve sembol renklerini ayrı tanımlar.
class TilePalette {
  final String id, name;
  final Color ivoryTop, ivoryMid, ivoryBottom, ivorySide, ivorySideDark, seam;
  final Color jadeLight, jade, jadeDark;
  final Color ink, inkSoft, red, redDark, green, greenDark, greenLight, blue, blueDark, gold, goldLight, amber;

  /// Sembol kabartmasının ışık ve gölge renkleri.
  final Color embossLight, embossShadow;

  /// Yüz çerçevesi rengi (saydam = yok).
  final Color frame;

  /// Sembol alanı boşluğu (küçük = iri sembol).
  final double inset;
  final bool forceIndex;

  /// Sembol modeli: 'klasik', 'bahce', 'deniz', 'gokyuzu'.
  final String motif;

  const TilePalette({
    required this.id,
    required this.name,
    this.ivoryTop = const Color(0xFFFFFCF3),
    this.ivoryMid = const Color(0xFFF7EEDB),
    this.ivoryBottom = const Color(0xFFE9DCBF),
    this.ivorySide = const Color(0xFFDCCBA6),
    this.ivorySideDark = const Color(0xFFC2AE84),
    this.seam = const Color(0xFFB08A45),
    this.jadeLight = const Color(0xFF2E9A7E),
    this.jade = const Color(0xFF1C7560),
    this.jadeDark = const Color(0xFF0B4234),
    this.ink = const Color(0xFF16233A),
    this.inkSoft = const Color(0xFF34435C),
    this.red = const Color(0xFFB3362C),
    this.redDark = const Color(0xFF7A1E16),
    this.green = const Color(0xFF1F7A5A),
    this.greenDark = const Color(0xFF0F4A36),
    this.greenLight = const Color(0xFF52A882),
    this.blue = const Color(0xFF2B4C8C),
    this.blueDark = const Color(0xFF172C57),
    this.gold = const Color(0xFFD4A03A),
    this.goldLight = const Color(0xFFFFD98A),
    this.amber = const Color(0xFFFFA726),
    this.embossLight = const Color(0xCCFFFFFF),
    this.embossShadow = const Color(0x403A2A10),
    this.frame = const Color(0x40B08A45),
    this.inset = 0.082,
    this.forceIndex = false,
    this.motif = 'klasik',
  });

  static const klasik = TilePalette(
    id: 'klasik',
    name: 'Vita Klasik',
    ivoryTop: Color(0xFFFFFFFF),
    ivoryMid: Color(0xFFF9FCFA),
    ivoryBottom: Color(0xFFEDF3F0),
    ivorySide: Color(0xFFE4ECE7),
    ivorySideDark: Color(0xFFCBD7D0),
    seam: Color(0xFFDDF0DE),
    jadeLight: Color(0xFF52CC4E),
    jade: Color(0xFF34AD3C),
    jadeDark: Color(0xFF1D7A27),
    ink: Color(0xFF153263),
    inkSoft: Color(0xFF334E7B),
    red: Color(0xFFC82829),
    redDark: Color(0xFF8F1516),
    green: Color(0xFF177E49),
    greenDark: Color(0xFF0C522E),
    greenLight: Color(0xFF43B573),
    blue: Color(0xFF1A438A),
    blueDark: Color(0xFF0F2859),
    frame: Color(0x00000000),
    inset: 0.075,
  );

  static const botanik = TilePalette(
    id: 'botanik',
    motif: 'botanik',
    name: 'Botanik',
    ivoryTop: Color(0xFFFBFCF0),
    ivoryMid: Color(0xFFEFF3DC),
    ivoryBottom: Color(0xFFDDE5C0),
    ivorySide: Color(0xFFCFD9AE),
    ivorySideDark: Color(0xFFADBB88),
    seam: Color(0xFF8D6E3F),
    jadeLight: Color(0xFF5D8C3A),
    jade: Color(0xFF3F6B25),
    jadeDark: Color(0xFF1E3A10),
    ink: Color(0xFF2B3A1E),
    inkSoft: Color(0xFF4A5A36),
    red: Color(0xFFB23A63),
    redDark: Color(0xFF7A1F42),
    blue: Color(0xFF2C7A86),
    blueDark: Color(0xFF15505A),
    green: Color(0xFF3E8E2F),
    greenDark: Color(0xFF225A17),
    greenLight: Color(0xFF7CC35E),
    frame: Color(0x507A8C4A),
  );

  static const gece = TilePalette(
    id: 'gece',
    motif: 'gece',
    name: 'Gece Taşları',
    ivoryTop: Color(0xFF2C3557),
    ivoryMid: Color(0xFF222A48),
    ivoryBottom: Color(0xFF181F38),
    ivorySide: Color(0xFF141A30),
    ivorySideDark: Color(0xFF0D1222),
    seam: Color(0xFFD4A84A),
    jadeLight: Color(0xFFE8C16A),
    jade: Color(0xFFB8862E),
    jadeDark: Color(0xFF6E4A12),
    ink: Color(0xFFF5E9D0),
    inkSoft: Color(0xFFD9CBA8),
    red: Color(0xFFFF8A65),
    redDark: Color(0xFFD84315),
    green: Color(0xFF81C784),
    greenDark: Color(0xFF388E3C),
    greenLight: Color(0xFFB9F6CA),
    blue: Color(0xFF64B5F6),
    blueDark: Color(0xFF1E88E5),
    embossLight: Color(0x33FFFFFF),
    embossShadow: Color(0x99000000),
    frame: Color(0x70D4A84A),
  );

  static const kontrast = TilePalette(
    id: 'kontrast',
    name: 'Büyük Kontrast',
    ivoryTop: Color(0xFFFFFFFF),
    ivoryMid: Color(0xFFFDFBF6),
    ivoryBottom: Color(0xFFF1ECE0),
    ink: Color(0xFF000000),
    inkSoft: Color(0xFF222222),
    red: Color(0xFFD50000),
    redDark: Color(0xFF8B0000),
    green: Color(0xFF00873E),
    greenDark: Color(0xFF004D23),
    blue: Color(0xFF0039CB),
    blueDark: Color(0xFF001F7A),
    frame: Color(0x00000000),
    inset: 0.06,
    forceIndex: true,
  );

  static const altin = TilePalette(
    id: 'altin',
    motif: 'altin',
    name: 'Altın Seri',
    seam: Color(0xFF8E6A1E),
    gold: Color(0xFF8C561F),
    jadeLight: Color(0xFFFFE08A),
    jade: Color(0xFFD9A93A),
    jadeDark: Color(0xFF8A6214),
    frame: Color(0x90C9972E),
  );

  static const mercan = TilePalette(
    id: 'mercan',
    motif: 'mercan',
    name: 'Mercan',
    ivoryTop: Color(0xFFFFF8F2),
    ivoryMid: Color(0xFFFCEDE3),
    ivoryBottom: Color(0xFFF2DCCD),
    ivorySide: Color(0xFFE8CDBB),
    ivorySideDark: Color(0xFFCFAE97),
    seam: Color(0xFFE07A5F),
    jadeLight: Color(0xFF3FB6C6),
    jade: Color(0xFF1E8C9C),
    jadeDark: Color(0xFF0D4E58),
    red: Color(0xFFE5654B),
    redDark: Color(0xFFA63A25),
    blue: Color(0xFF1E8C9C),
    blueDark: Color(0xFF0D5560),
    frame: Color(0x60E07A5F),
  );

  static const lavanta = TilePalette(
    id: 'lavanta',
    motif: 'lavanta',
    name: 'Lavanta',
    ivoryTop: Color(0xFFFCFAFF),
    ivoryMid: Color(0xFFF1ECFA),
    ivoryBottom: Color(0xFFE3DAF2),
    ivorySide: Color(0xFFD6CBEA),
    ivorySideDark: Color(0xFFB7A8D4),
    seam: Color(0xFF9C7CC9),
    jadeLight: Color(0xFFB394E0),
    jade: Color(0xFF8A67C2),
    jadeDark: Color(0xFF4E3478),
    ink: Color(0xFF3B2A5A),
    inkSoft: Color(0xFF5E4A80),
    red: Color(0xFFE0708C),
    redDark: Color(0xFFA8435D),
    green: Color(0xFF5BAA8A),
    greenDark: Color(0xFF2F7058),
    blue: Color(0xFF6F82D6),
    blueDark: Color(0xFF3F4F9E),
    frame: Color(0x609C7CC9),
  );

  static const obsidyen = TilePalette(
    id: 'obsidyen',
    motif: 'obsidyen',
    name: 'Obsidyen',
    ivoryTop: Color(0xFF2A2A2E),
    ivoryMid: Color(0xFF1F1F23),
    ivoryBottom: Color(0xFF151518),
    ivorySide: Color(0xFF101012),
    ivorySideDark: Color(0xFF08080A),
    seam: Color(0xFFE2A93B),
    jadeLight: Color(0xFFE0415B),
    jade: Color(0xFFB0213A),
    jadeDark: Color(0xFF5E0B1B),
    ink: Color(0xFFFFE9B8),
    inkSoft: Color(0xFFE2C98F),
    red: Color(0xFFFF5A6E),
    redDark: Color(0xFFC0213A),
    green: Color(0xFF7CDFA0),
    greenDark: Color(0xFF2E9A5E),
    greenLight: Color(0xFFB9F6CA),
    blue: Color(0xFF7FB8FF),
    blueDark: Color(0xFF2F6FD0),
    embossLight: Color(0x22FFFFFF),
    embossShadow: Color(0xAA000000),
    frame: Color(0x90E2A93B),
  );

  static const bahce = TilePalette(
    id: 'bahce',
    name: 'Bahçe',
    motif: 'bahce',
    ivoryTop: Color(0xFFFFF8E6),
    ivoryMid: Color(0xFFF5E9CD),
    ivoryBottom: Color(0xFFE3D2AC),
    ivorySide: Color(0xFFD6D6AE),
    ivorySideDark: Color(0xFFB5B78A),
    seam: Color(0xFF9C7A3C),
    jadeLight: Color(0xFF6FAE4A),
    jade: Color(0xFF4A8A2E),
    jadeDark: Color(0xFF244A14),
    red: Color(0xFFA12E37),
    redDark: Color(0xFF681F26),
    blue: Color(0xFF244568),
    blueDark: Color(0xFF172F4E),
    green: Color(0xFF296B38),
    greenDark: Color(0xFF225A17),
    greenLight: Color(0xFF8CCB6A),
    frame: Color(0x3F8A6B38),
    inset: 0.08,
  );

  static const deniz = TilePalette(
    id: 'deniz',
    name: 'Deniz',
    motif: 'deniz',
    ivoryTop: Color(0xFFF7FBFC),
    ivoryMid: Color(0xFFE8F2F4),
    ivoryBottom: Color(0xFFD3E4E8),
    ivorySide: Color(0xFFC2D7DC),
    ivorySideDark: Color(0xFF9DB9C0),
    seam: Color(0xFFE07A5F),
    jadeLight: Color(0xFF3FA7C6),
    jade: Color(0xFF1E7896),
    jadeDark: Color(0xFF0C3E52),
    red: Color(0xFFE0674E),
    redDark: Color(0xFF9E3624),
    green: Color(0xFF1E8C8C),
    greenDark: Color(0xFF0D5555),
    greenLight: Color(0xFF6CC7C0),
    blue: Color(0xFF2A62B0),
    blueDark: Color(0xFF143A70),
    frame: Color(0x5A3FA7C6),
  );

  static const gokyuzu = TilePalette(
    id: 'gokyuzu',
    name: 'Gökyüzü',
    motif: 'gokyuzu',
    ivoryTop: Color(0xFF2E3866),
    ivoryMid: Color(0xFF242C55),
    ivoryBottom: Color(0xFF1A2042),
    ivorySide: Color(0xFF151A36),
    ivorySideDark: Color(0xFF0C1024),
    seam: Color(0xFFD4A84A),
    jadeLight: Color(0xFF8C7BE0),
    jade: Color(0xFF5E4DB0),
    jadeDark: Color(0xFF2E2266),
    ink: Color(0xFFF5E9D0),
    inkSoft: Color(0xFFCFC2E8),
    red: Color(0xFFFF8A80),
    redDark: Color(0xFFC75050),
    green: Color(0xFF7EE0C0),
    greenDark: Color(0xFF3A9A7E),
    greenLight: Color(0xFFB9F6E0),
    blue: Color(0xFF8FB8FF),
    blueDark: Color(0xFF4A72C8),
    gold: Color(0xFFFFD06A),
    goldLight: Color(0xFFFFE9A8),
    embossLight: Color(0x22FFFFFF),
    embossShadow: Color(0xAA000000),
    frame: Color(0x70D4A84A),
  );

  static const ziyafet = TilePalette(
    id: 'ziyafet',
    name: 'Ziyafet',
    motif: 'ziyafet',
    ivoryTop: Color(0xFFFFFAF0),
    ivoryMid: Color(0xFFFAEEDC),
    ivoryBottom: Color(0xFFF0DCC0),
    ivorySide: Color(0xFFE6CBA6),
    ivorySideDark: Color(0xFFC9A57A),
    seam: Color(0xFFB8862E),
    jadeLight: Color(0xFFD9784A),
    jade: Color(0xFFB0532C),
    jadeDark: Color(0xFF6E2C14),
    red: Color(0xFFC0392B),
    redDark: Color(0xFF7E1F16),
    green: Color(0xFF5A9A3A),
    greenDark: Color(0xFF2F5E1C),
    blue: Color(0xFF3A6EA8),
    blueDark: Color(0xFF1E4470),
    frame: Color(0x5AB0532C),
  );

  /// Renk körlüğü (kırmızı-yeşil: protan/deutan): Okabe-Ito renkleri; kırmızı
  /// cıvaya, yeşil mavimsi yeşile kayar, parlaklık farkı büyür; köşe rakamı hep açık.
  static const renkKorKY = TilePalette(
    id: 'renkkor_ky',
    name: 'Renk Dostu (kırmızı-yeşil)',
    ivoryTop: Color(0xFFFFFFFF),
    ivoryMid: Color(0xFFFBFAF6),
    ivoryBottom: Color(0xFFEFEBE0),
    ink: Color(0xFF111111),
    inkSoft: Color(0xFF333333),
    red: Color(0xFFD55E00),
    redDark: Color(0xFF8A3C00),
    green: Color(0xFF009E73),
    greenDark: Color(0xFF00604A),
    greenLight: Color(0xFF56C8A6),
    blue: Color(0xFF0060A8),
    blueDark: Color(0xFF003A66),
    frame: Color(0x00000000),
    inset: 0.065,
    forceIndex: true,
  );

  /// Renk körlüğü (mavi-sarı: tritan): mavi koyu mürekkebe, yeşil orta tona çekilir.
  static const renkKorMS = TilePalette(
    id: 'renkkor_ms',
    name: 'Renk Dostu (mavi-sarı)',
    ivoryTop: Color(0xFFFFFFFF),
    ivoryMid: Color(0xFFFBFAF6),
    ivoryBottom: Color(0xFFEFEBE0),
    ink: Color(0xFF111111),
    inkSoft: Color(0xFF333333),
    red: Color(0xFFCC2B2B),
    redDark: Color(0xFF861818),
    green: Color(0xFF3D8B5A),
    greenDark: Color(0xFF1F5535),
    greenLight: Color(0xFF7BC296),
    blue: Color(0xFF1B1F3B),
    blueDark: Color(0xFF0A0C1C),
    frame: Color(0x00000000),
    inset: 0.065,
    forceIndex: true,
  );

  static const all = [klasik, bahce, deniz, gokyuzu, ziyafet, botanik, gece, kontrast, renkKorKY, renkKorMS, altin, mercan, lavanta, obsidyen];

  static TilePalette byId(String id) => all.firstWhere((p) => p.id == id, orElse: () => klasik);
}

/// Çizim sırasında etkin palet (yüzler tek iş parçacığında pişirilir).
TilePalette _p = TilePalette.klasik;

/// Taş gövdesi ve yüz görselleri; çözünürlüğe göre önbelleğe alınır.
class TileArt {
  final TileMetrics m;
  final double dpr;
  final bool cornerIndex;
  late final ui.Image body;
  late final ui.Image shadow;

  /// Taşın sırtı (açılışta dönmeden önce görünür).
  late final ui.Image back;

  /// Üst yüzden geçen çapraz ışık bandı.
  late final ui.Image shine;
  final Map<int, ui.Image> _faces = {};

  final TilePalette palette;

  TileArt(this.m, this.dpr, {this.cornerIndex = false, this.palette = TilePalette.klasik}) {
    _p = palette;
    body = _record(m.w + m.dx, m.h + m.dy, _paintBody);
    shadow = _record(m.w + m.dx + 40, m.h + m.dy + 44, _paintShadow);
    back = _record(m.w, m.h, _paintBack);
    shine = _record(m.w * 0.6, m.h * 1.8, (c) {
      final w = m.w * 0.6, h = m.h * 1.8;
      // Yatay yumuşak bant; çizerken döndürülür.
      const steps = 24;
      for (var k = 0; k < steps; k++) {
        final t = (k + 0.5) / steps;
        final a = math.pow(math.sin(t * math.pi), 2.5) * 0.85;
        c.drawRect(Rect.fromLTWH(w * k / steps, 0, w / steps + 0.5, h),
            Paint()..color = Color.fromRGBO(255, 255, 240, a.toDouble()));
      }
    });
  }

  void _paintBack(Canvas c) {
    const gap = 1.4;
    final top = RRect.fromRectAndRadius(
      Rect.fromLTWH(gap, gap, m.w - gap * 2, m.h - gap * 2),
      Radius.circular(m.radius),
    );
    c.drawRRect(top, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(m.w, m.h), [_p.jadeLight, _p.jade, _p.jadeDark], [0, 0.5, 1]));
    // Altın kakma: iç çerçeve ve ortada sekiz köşeli yıldız
    final gold = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = m.w * 0.025
      ..color = _p.goldLight.withValues(alpha: 0.85);
    c.drawRRect(top.deflate(m.w * 0.1), gold);
    final ctr = Offset(m.w / 2, m.h / 2);
    final star = Path();
    for (var k = 0; k < 16; k++) {
      final a = k * math.pi / 8;
      final r = k.isEven ? m.w * 0.3 : m.w * 0.17;
      final p = ctr + Offset(math.cos(a), math.sin(a)) * r;
      k == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    c.drawPath(star, gold);
    c.drawCircle(ctr, m.w * 0.07, Paint()..color = _p.goldLight);
    c.drawRRect(top.deflate(1.5), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0x55FFFFFF));
  }

  ui.Image face(int f) => _faces[f] ??= _record(m.w, m.h, (c) {
        _p = palette;
        final r = Rect.fromLTWH(0, 0, m.w, m.h);
        // Sembolü ayrı resme kaydet, sonra kabartma olarak üç kez bas.
        final rec = ui.PictureRecorder();
        paintFace(Canvas(rec), f, r, cornerIndex || palette.forceIndex);
        final pic = rec.endRecording();
        void tinted(Offset o, Color col) {
          c.saveLayer(r.inflate(4), Paint()..colorFilter = ColorFilter.mode(col, BlendMode.srcIn));
          c.translate(o.dx, o.dy);
          c.drawPicture(pic);
          c.restore();
        }
        _paintFrame(c, r);
        tinted(Offset(m.w * 0.012, m.w * 0.018), palette.embossShadow);
        tinted(Offset(-m.w * 0.009, -m.w * 0.009), palette.embossLight);
        c.drawPicture(pic);
        pic.dispose();
      });

  /// İnce altın kakma çerçeve ve köşe noktaları.
  void _paintFrame(Canvas c, Rect r) {
    if (palette.frame.a == 0) return;
    final fr = RRect.fromRectAndRadius(r.deflate(m.w * 0.055), Radius.circular(m.radius * 0.7));
    c.drawRRect(fr, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = m.w * 0.012
      ..color = palette.frame);
    final dot = Paint()..color = palette.frame;
    for (final o in [fr.outerRect.topLeft, fr.outerRect.topRight, fr.outerRect.bottomLeft, fr.outerRect.bottomRight]) {
      final dir = Offset(o.dx < r.center.dx ? 1 : -1, o.dy < r.center.dy ? 1 : -1);
      c.drawCircle(o + dir * m.w * 0.045, m.w * 0.016, dot);
    }
  }

  ui.Image _record(double w, double h, void Function(Canvas) paint) {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    c.scale(dpr);
    paint(c);
    final pic = rec.endRecording();
    final img = pic.toImageSync((w * dpr).ceil(), (h * dpr).ceil());
    pic.dispose();
    return img;
  }

  void dispose() {
    body.dispose();
    shadow.dispose();
    back.dispose();
    shine.dispose();
    for (final i in _faces.values) {
      i.dispose();
    }
  }

  /// Gövde: Yan yana ve üst üste taşları jilet gibi ayıran 3B blok kalınlığı,
  /// derz boşluğu, sağ-yan / ön-alt ışık farkı ve net koyu dış kontur.
  void _paintBody(Canvas c) {
    const gap = 1.4;
    final r = Radius.circular(m.radius);
    final dx = m.dx, dy = m.dy;
    final faceRect = Rect.fromLTWH(gap, gap, m.w - gap * 2, m.h - gap * 2);
    final top = RRect.fromRectAndRadius(faceRect, r);

    // En alt dış 3B taban koyu çerçevesi (üst üste ve yan yana taşları keskin ayırır)
    c.drawRRect(
      top.shift(Offset(dx, dy)).inflate(0.8),
      Paint()..color = const Color(0xCC0D2419),
    );

    // 3B blok ekstrüzyonu: sağ yan duvar daha koyu gölgeli, alt ön dudak canlı ışıklı.
    const steps = 18;
    for (var k = steps; k >= 1; k--) {
      final t = k / steps; // 1 = en alt taban
      final shifted = top.shift(Offset(dx * t, dy * t));
      final Color frontCol;
      final Color sideCol;
      if (t > 0.36) {
        final gt = ((t - 0.36) / 0.64).clamp(0.0, 1.0);
        frontCol = Color.lerp(_p.jadeLight, _p.jade, gt)!;
        sideCol = Color.lerp(_p.jade, _p.jadeDark, (gt * 0.85 + 0.15).clamp(0.0, 1.0))!;
      } else {
        final it = (t / 0.36).clamp(0.0, 1.0);
        frontCol = Color.lerp(_p.ivorySide, _p.ivorySideDark, it * 0.7)!;
        sideCol = Color.lerp(_p.ivorySideDark, const Color(0xFF93A69D), 0.45 + it * 0.45)!;
      }
      c.drawRRect(
        shifted,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(shifted.left + shifted.width * 0.62, shifted.bottom),
            Offset(shifted.right, shifted.top + shifted.height * 0.45),
            [frontCol, sideCol],
          ),
      );
    }

    // Fildişi pah ile yeşil taban arasındaki ince parlak birleşim çizgisi
    c.drawRRect(
      top.shift(Offset(dx * 0.37, dy * 0.37)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0x88FFFFFF),
    );

    // 3B bloğun en dış kenar konturu
    c.drawRRect(
      top.shift(Offset(dx, dy)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xBF0B2217),
    );

    // Üst yüz: hafif bombeli, pürüzsüz porselen beyazı
    c.drawRRect(
      top,
      Paint()
        ..shader = ui.Gradient.linear(
          faceRect.topLeft,
          faceRect.bottomRight,
          [_p.ivoryTop, _p.ivoryMid, _p.ivoryBottom],
          const [0.0, 0.62, 1.0],
        ),
    );

    // Üst yüz iç pahı: sol-üst parlak ışık, sağ-alt yumuşak derinlik
    c.drawRRect(
      top.deflate(1.4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..shader = ui.Gradient.linear(
          faceRect.topLeft,
          faceRect.bottomRight,
          const [Color(0xFAFFFFFF), Color(0x44FFFFFF), Color(0x405A7268)],
          const [0.0, 0.52, 1.0],
        ),
    );

    // Üst yüzün 4 kenarını da beyaz taşlar üzerinde net gösteren keskin kontur
    c.drawRRect(
      top,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..color = const Color(0xFF4B645A),
    );
  }

  void _paintShadow(Canvas c) {
    // 1) 360 derece çevresel temas gölgesi (üst ve sol kenarı da alttaki beyaz taştan ayırır)
    final aoRect = Rect.fromLTWH(18, 18, m.w + m.dx + 4, m.h + m.dy + 4);
    c.drawRRect(
      RRect.fromRectAndRadius(aoRect, Radius.circular(m.radius * 1.15)),
      Paint()
        ..color = const Color(0x9E00120A)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5.0),
    );
    // 2) Aşağı ve sağa düşen derin 3B katman gölgesi
    final dropRect = Rect.fromLTWH(23, 26, m.w + m.dx + 3, m.h + m.dy + 4);
    c.drawRRect(
      RRect.fromRectAndRadius(dropRect, Radius.circular(m.radius * 1.2)),
      Paint()
        ..color = const Color(0xB8001008)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9.5),
    );
  }
}

// ---------------------------------------------------------------------------
// Yüz çizimleri: özgün, vektörel.

void paintFace(Canvas c, int f, Rect r, bool corner) {
  final inner = r.deflate(r.width * _p.inset);
  if (_paintMotifFace(c, f, inner)) {
    if (corner) _cornerIndex(c, r, f);
    return;
  }
  final rank = TileFace.rankOf(f);
  switch (TileFace.suitOf(f)) {
    case Suit.dots:
      _dots(c, inner, rank);
    case Suit.bamboo:
      _bamboo(c, inner, rank);
    case Suit.characters:
      _numeral(c, inner, rank);
    case Suit.wind:
      _wind(c, inner, rank);
    case Suit.dragon:
      _dragon(c, inner, rank);
    case Suit.flower:
      _flower(c, inner, rank);
    case Suit.season:
      _season(c, inner, rank);
  }
  if (corner) _cornerIndex(c, r, f);
}

const _pips = <int, List<Offset>>{
  1: [Offset(.5, .5)],
  2: [Offset(.5, .24), Offset(.5, .76)],
  3: [Offset(.22, .2), Offset(.5, .5), Offset(.78, .8)],
  4: [Offset(.27, .25), Offset(.73, .25), Offset(.27, .75), Offset(.73, .75)],
  5: [Offset(.25, .2), Offset(.75, .2), Offset(.5, .5), Offset(.25, .8), Offset(.75, .8)],
  6: [Offset(.28, .18), Offset(.72, .18), Offset(.28, .5), Offset(.72, .5), Offset(.28, .82), Offset(.72, .82)],
  7: [Offset(.2, .13), Offset(.5, .23), Offset(.8, .33), Offset(.28, .62), Offset(.72, .62), Offset(.28, .87), Offset(.72, .87)],
  8: [Offset(.28, .13), Offset(.72, .13), Offset(.28, .38), Offset(.72, .38), Offset(.28, .62), Offset(.72, .62), Offset(.28, .87), Offset(.72, .87)],
  9: [Offset(.2, .17), Offset(.5, .17), Offset(.8, .17), Offset(.2, .5), Offset(.5, .5), Offset(.8, .5), Offset(.2, .83), Offset(.5, .83), Offset(.8, .83)],
};

Offset _at(Rect r, Offset p) => Offset(r.left + r.width * p.dx, r.top + r.height * p.dy);

/// Sırlı seramik boncuk.
void _bead(Canvas c, Offset p, double rad, Color col, Color dark) {
  c.drawCircle(p + Offset(rad * 0.08, rad * 0.12), rad, Paint()..color = const Color(0x30000000));
  c.drawCircle(
      p,
      rad,
      Paint()
        ..shader = ui.Gradient.radial(p - Offset(rad * 0.35, rad * 0.35), rad * 1.4,
            [Color.lerp(col, const Color(0xFFFFFFFF), 0.25)!, col, dark], [0, 0.55, 1]));
  c.drawCircle(p, rad * 0.58, Paint()..color = _p.ivoryTop);
  c.drawCircle(
      p,
      rad * 0.42,
      Paint()
        ..shader = ui.Gradient.radial(p - Offset(rad * 0.15, rad * 0.15), rad * 0.5,
            [Color.lerp(col, const Color(0xFFFFFFFF), 0.2)!, dark]));
  c.drawCircle(p - Offset(rad * 0.45, rad * 0.45), rad * 0.16, Paint()..color = const Color(0xCCFFFFFF));
}

void _dots(Canvas c, Rect r, int n) {
  final pts = _pips[n]!;
  if (n == 1) {
    final p = r.center;
    final rad = r.width * 0.42;
    for (var k = 0; k < 12; k++) {
      final a = k * math.pi / 6;
      c.drawCircle(p + Offset(math.cos(a), math.sin(a)) * rad * 0.98, rad * 0.11,
          Paint()..color = k.isEven ? _p.green : _p.gold);
    }
    _bead(c, p, rad * 0.8, _p.red, _p.redDark);
    return;
  }
  final rad = r.width * (n <= 4 ? 0.192 : (n <= 6 ? 0.164 : 0.138));
  final b = (_p.blue, _p.blueDark), g = (_p.green, _p.greenDark), rd = (_p.red, _p.redDark);
  // Her sayının sabit, dengeli renk düzeni (rastgele karışım yok).
  final scheme = switch (n) {
    2 => [b, g],
    3 => [b, rd, g],
    4 => [b, g, g, b],
    5 => [b, g, rd, g, b],
    6 => [g, g, rd, rd, rd, rd],
    7 => [g, g, g, rd, rd, rd, rd],
    8 => [b, b, b, b, b, b, b, b],
    _ => [b, b, b, rd, rd, rd, g, g, g],
  };
  for (var i = 0; i < pts.length; i++) {
    final (col, dark) = scheme[i];
    _bead(c, _at(r, pts[i]), rad, col, dark);
  }
}

void _stick(Canvas c, Offset p, double wid, double len, Color col, Color dark) {
  final rect = Rect.fromCenter(center: p, width: wid, height: len);
  final rr = RRect.fromRectAndRadius(rect, Radius.circular(wid * 0.45));
  c.drawRRect(rr.shift(Offset(wid * 0.1, wid * 0.12)), Paint()..color = const Color(0x30000000));
  c.drawRRect(
      rr,
      Paint()
        ..shader = ui.Gradient.linear(rect.centerLeft, rect.centerRight,
            [dark, Color.lerp(col, const Color(0xFFFFFFFF), 0.3)!, col, dark], [0, 0.3, 0.65, 1]));
  // boğumlar
  final node = Paint()
    ..color = dark
    ..strokeWidth = wid * 0.22
    ..strokeCap = StrokeCap.round;
  for (final t in [-0.18, 0.18]) {
    final y = p.dy + len * t;
    c.drawLine(Offset(rect.left + wid * 0.12, y), Offset(rect.right - wid * 0.12, y), node);
  }
  c.drawLine(Offset(rect.left + wid * 0.3, rect.top + wid * 0.5), Offset(rect.left + wid * 0.3, rect.bottom - wid * 0.5),
      Paint()
        ..color = const Color(0x66FFFFFF)
        ..strokeWidth = wid * 0.12
        ..strokeCap = StrokeCap.round);
}

void _bamboo(Canvas c, Rect r, int n) {
  if (n == 1) {
    // Yeşim kuşu yerine özgün motif: üç yapraklı bambu filizi ve kırmızı tomurcuk
    _stick(c, Offset(r.center.dx, r.center.dy + r.height * 0.12), r.width * 0.16, r.height * 0.72, _p.green, _p.greenDark);
    for (final (sg, ang, len) in [(-1.0, -0.6, 0.55), (1.0, 0.5, 0.6), (-1.0, -1.1, 0.42)]) {
      c.save();
      c.translate(r.center.dx, r.top + r.height * 0.3);
      c.rotate(ang);
      final l = r.width * len;
      final leaf = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(sg * l * 0.2, -l * 0.35, 0, -l)
        ..quadraticBezierTo(-sg * l * 0.2, -l * 0.35, 0, 0);
      c.drawPath(
          leaf,
          Paint()
            ..shader = ui.Gradient.linear(Offset.zero, Offset(0, -l), [_p.greenDark, _p.greenLight]));
      c.restore();
    }
    _bead(c, Offset(r.center.dx, r.top + r.height * 0.12), r.width * 0.12, _p.red, _p.redDark);
    return;
  }
  final pts = _pips[n]!;
  final len = r.height * (n <= 3 ? 0.43 : (n <= 6 ? 0.31 : 0.24));
  final wid = r.width * 0.195;
  for (var i = 0; i < pts.length; i++) {
    final mid = n >= 5 && n.isOdd && i == pts.length ~/ 2;
    _stick(c, _at(r, pts[i]), wid, len, mid ? _p.red : _p.green, mid ? _p.redDark : _p.greenDark);
  }
}

TextStyle _serif(double size, Color col, {double weight = 800}) => TextStyle(
      fontFamily: 'Fraunces',
      fontSize: size,
      color: col,
      height: 1.0,
      fontVariations: [ui.FontVariation('wght', weight), const ui.FontVariation('SOFT', 100), const ui.FontVariation('opsz', 72)],
    );

void _text(Canvas c, String s, Offset center, TextStyle style) {
  final tp = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();
  tp.paint(c, center - Offset(tp.width / 2, tp.height / 2));
}

/// Kabartma yazı: altta açık gölge, üstte mürekkep.
void _embossed(Canvas c, String s, Offset center, double size, Color col) {
  _text(c, s, center + Offset(size * 0.02, size * 0.035), _serif(size, const Color(0x66FFFFFF)));
  _text(c, s, center, _serif(size, col));
}

/// Fırça darbesi: başı ve sonu yumuşatılmış kaligrafik çizgi.
void _brush(Canvas c, Offset a, Offset b, double w, Color col) {
  c.drawLine(
    a,
    b,
    Paint()
      ..color = col
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke,
  );
}

/// Vita Mahjong tarzı geleneksel fırça karakter taşları (一..九) + sol üst küçük rakam.
void _numeral(Canvas c, Rect r, int n) {
  final col = _p.blue;
  final sw = r.width * 0.105;
  final area = Rect.fromLTRB(
    r.left + r.width * 0.12,
    r.top + r.height * 0.14,
    r.right - r.width * 0.12,
    r.top + r.height * 0.64,
  );
  Offset pt(double ux, double uy) =>
      Offset(area.left + area.width * ux, area.top + area.height * uy);

  switch (n) {
    case 1: // 一
      _brush(c, pt(0.06, 0.50), pt(0.94, 0.46), sw * 1.25, col);
    case 2: // 二
      _brush(c, pt(0.18, 0.30), pt(0.82, 0.27), sw * 1.1, col);
      _brush(c, pt(0.06, 0.72), pt(0.94, 0.68), sw * 1.2, col);
    case 3: // 三
      _brush(c, pt(0.16, 0.18), pt(0.84, 0.15), sw * 1.05, col);
      _brush(c, pt(0.22, 0.47), pt(0.78, 0.45), sw * 1.0, col);
      _brush(c, pt(0.05, 0.78), pt(0.95, 0.74), sw * 1.18, col);
    case 4: // 四
      final box = Rect.fromPoints(pt(0.10, 0.16), pt(0.90, 0.80));
      c.drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(sw * 0.5)),
        Paint()
          ..color = col
          ..style = PaintingStyle.stroke
          ..strokeWidth = sw * 0.92,
      );
      _brush(c, pt(0.38, 0.20), pt(0.28, 0.62), sw * 0.85, col);
      _brush(c, pt(0.62, 0.20), pt(0.66, 0.58), sw * 0.85, col);
      _brush(c, pt(0.66, 0.58), pt(0.80, 0.58), sw * 0.8, col);
    case 5: // 五
      _brush(c, pt(0.16, 0.16), pt(0.84, 0.14), sw, col);
      _brush(c, pt(0.48, 0.16), pt(0.34, 0.80), sw, col);
      _brush(c, pt(0.22, 0.46), pt(0.76, 0.44), sw * 0.95, col);
      _brush(c, pt(0.76, 0.44), pt(0.70, 0.80), sw * 0.95, col);
      _brush(c, pt(0.06, 0.82), pt(0.94, 0.80), sw * 1.1, col);
    case 6: // 六
      _brush(c, pt(0.46, 0.08), pt(0.52, 0.24), sw * 1.1, col);
      _brush(c, pt(0.08, 0.34), pt(0.92, 0.31), sw * 1.1, col);
      _brush(c, pt(0.36, 0.46), pt(0.14, 0.84), sw * 1.05, col);
      _brush(c, pt(0.64, 0.46), pt(0.86, 0.84), sw * 1.05, col);
    case 7: // 七
      _brush(c, pt(0.10, 0.44), pt(0.90, 0.34), sw * 1.05, col);
      _brush(c, pt(0.42, 0.12), pt(0.42, 0.74), sw * 1.05, col);
      _brush(c, pt(0.42, 0.74), pt(0.86, 0.74), sw * 1.05, col);
    case 8: // 八
      _brush(c, pt(0.38, 0.22), pt(0.10, 0.82), sw * 1.15, col);
      _brush(c, pt(0.58, 0.20), pt(0.90, 0.82), sw * 1.15, col);
    default: // 九
      _brush(c, pt(0.44, 0.10), pt(0.14, 0.84), sw * 1.05, col);
      _brush(c, pt(0.16, 0.34), pt(0.74, 0.30), sw * 1.0, col);
      _brush(c, pt(0.74, 0.30), pt(0.68, 0.78), sw * 1.0, col);
      _brush(c, pt(0.68, 0.78), pt(0.90, 0.78), sw * 0.95, col);
  }

  // Alt kırmızı kaligrafik karakter damgası (萬 stili zarif fırça imzası)
  final rs = sw * 0.82;
  final by = r.top + r.height * 0.74;
  final bh = r.height * 0.20;
  final bx0 = r.left + r.width * 0.22, bx1 = r.right - r.width * 0.22;
  _brush(c, Offset(bx0, by), Offset(bx1, by), rs, _p.red);
  _brush(c, Offset(r.center.dx, by - bh * 0.22), Offset(r.center.dx, by + bh), rs, _p.red);
  _brush(c, Offset(bx0 + r.width * 0.05, by + bh * 0.48), Offset(bx1 - r.width * 0.05, by + bh * 0.48), rs * 0.9, _p.red);
  _brush(c, Offset(bx0 + r.width * 0.08, by + bh * 0.95), Offset(bx1 - r.width * 0.08, by + bh * 0.95), rs * 0.95, _p.red);
}

void _wind(Canvas c, Rect r, int n) {
  // 1 Doğu, 2 Güney, 3 Batı, 4 Kuzey — pusula gülü, yön kolu vurgulu.
  const letters = ['D', 'G', 'B', 'K'];
  final ctr = Offset(r.center.dx, r.top + r.height * 0.37);
  final len = r.width * 0.44;
  c.drawCircle(ctr, len * 0.98, Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = r.width * 0.025
    ..color = _p.inkSoft.withValues(alpha: 0.35));
  for (var k = 0; k < 4; k++) {
    final a = k * math.pi / 2;
    final main = k == n - 1; // D, G, B, K sırası açılarla aynı
    c.save();
    c.translate(ctr.dx, ctr.dy);
    c.rotate(a);
    final l = main ? len : len * 0.62;
    final w = len * 0.2;
    final left = Path()
      ..moveTo(0, 0)
      ..lineTo(l, 0)
      ..lineTo(w, -w)
      ..close();
    final right = Path()
      ..moveTo(0, 0)
      ..lineTo(l, 0)
      ..lineTo(w, w)
      ..close();
    c.drawPath(left, Paint()..color = main ? _p.red : _p.blue);
    c.drawPath(right, Paint()..color = main ? _p.redDark : _p.blueDark);
    c.restore();
  }
  c.drawCircle(ctr, len * 0.12, Paint()..color = _p.goldLight);
  _embossed(c, letters[n - 1], Offset(r.center.dx, r.bottom - r.height * 0.13), r.height * 0.27, _p.ink);
}

void _dragon(Canvas c, Rect r, int n) {
  final ctr = r.center;
  final sw = r.width * 0.11;
  switch (n) {
    case 1: // Kırmızı Ejder: kalın kaligrafik 中
      final box = Rect.fromCenter(
        center: Offset(ctr.dx, ctr.dy - r.height * 0.04),
        width: r.width * 0.68,
        height: r.height * 0.32,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(box, Radius.circular(sw * 0.35)),
        Paint()
          ..color = _p.red
          ..style = PaintingStyle.stroke
          ..strokeWidth = sw * 0.95,
      );
      _brush(
        c,
        Offset(ctr.dx, r.top + r.height * 0.10),
        Offset(ctr.dx, r.bottom - r.height * 0.08),
        sw * 1.15,
        _p.red,
      );
    case 2: // Yeşil Ejder: Vita tarzı oymalı yeşim çerçeve motifi
      final outer = Rect.fromCenter(center: ctr, width: r.width * 0.76, height: r.height * 0.72);
      final pnt = Paint()
        ..color = _p.green
        ..style = PaintingStyle.stroke
        ..strokeWidth = sw * 0.95
        ..strokeCap = StrokeCap.round;
      c.drawRRect(RRect.fromRectAndRadius(outer, Radius.circular(r.width * 0.08)), pnt);
      c.drawCircle(ctr, r.width * 0.20, pnt..strokeWidth = sw * 0.85);
      for (final o in [outer.topLeft, outer.topRight, outer.bottomLeft, outer.bottomRight]) {
        c.drawCircle(o, sw * 0.55, Paint()..color = _p.greenDark);
      }
    default: // Beyaz Ejder: çift renkli klasik iç-dış çerçeve
      final fr = Rect.fromCenter(center: ctr, width: r.width * 0.82, height: r.height * 0.78);
      c.drawRRect(
        RRect.fromRectAndRadius(fr, Radius.circular(r.width * 0.08)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r.width * 0.075
          ..color = _p.green,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(fr.deflate(r.width * 0.13), Radius.circular(r.width * 0.05)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r.width * 0.045
          ..color = _p.red,
      );
  }
}

void _flower(Canvas c, Rect r, int n) {
  const petalsBy = [5, 6, 8, 4];
  final colors = [
    (Color.lerp(_p.red, const Color(0xFFFFFFFF), 0.35)!, _p.red),
    (Color.lerp(_p.red, _p.blue, 0.5)!, Color.lerp(_p.redDark, _p.blueDark, 0.5)!),
    (_p.goldLight, _p.gold),
    (_p.red, _p.redDark),
  ];
  final (light, dark) = colors[n - 1];
  final petals = petalsBy[n - 1];
  final ctr = Offset(r.center.dx, r.top + r.height * 0.38);
  final pr = r.width * 0.21;
  final stem = Path()
    ..moveTo(ctr.dx, ctr.dy)
    ..quadraticBezierTo(ctr.dx - r.width * 0.1, r.bottom - r.height * 0.25, ctr.dx, r.bottom);
  c.drawPath(stem, Paint()
    ..style = PaintingStyle.stroke
    ..color = _p.green
    ..strokeWidth = r.width * 0.05);
  final lf = Path()
    ..moveTo(ctr.dx - r.width * 0.05, r.bottom - r.height * 0.2)
    ..quadraticBezierTo(ctr.dx + r.width * 0.3, r.bottom - r.height * 0.35, ctr.dx + r.width * 0.35, r.bottom - r.height * 0.15)
    ..quadraticBezierTo(ctr.dx + r.width * 0.1, r.bottom - r.height * 0.1, ctr.dx - r.width * 0.05, r.bottom - r.height * 0.2);
  c.drawPath(lf, Paint()..color = _p.greenLight);
  for (var k = 0; k < petals; k++) {
    final a = k * 2 * math.pi / petals - math.pi / 2;
    c.save();
    c.translate(ctr.dx, ctr.dy);
    c.rotate(a);
    final petal = Rect.fromCenter(center: Offset(pr * 0.75, 0), width: pr * 1.35, height: pr * (petals > 6 ? 0.7 : 0.95));
    c.drawOval(petal, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(pr * 1.5, 0), [dark, light]));
    c.restore();
  }
  c.drawCircle(ctr, pr * 0.42, Paint()..shader = ui.Gradient.radial(ctr - Offset(pr * 0.1, pr * 0.1), pr * 0.5, [_p.goldLight, _p.gold]));
  _text(c, '$n', Offset(r.right - r.width * 0.06, r.bottom - r.height * 0.08), _serif(r.height * 0.17, _p.inkSoft, weight: 700));
}

void _season(Canvas c, Rect r, int n) {
  final ctr = Offset(r.center.dx, r.top + r.height * 0.42);
  final s = r.width * 0.36;
  switch (n) {
    case 1: // İlkbahar: tomurcuklu dal
      final br = Paint()
        ..color = _p.inkSoft
        ..strokeWidth = s * 0.14
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final p = Path()
        ..moveTo(ctr.dx - s * 1.1, ctr.dy + s * 1.2)
        ..quadraticBezierTo(ctr.dx - s * 0.2, ctr.dy + s * 0.3, ctr.dx + s * 0.9, ctr.dy - s * 1.0);
      c.drawPath(p, br);
      for (final (dx, dy, rr) in [(0.75, -0.85, 0.32), (-0.1, 0.05, 0.36), (0.45, -0.25, 0.26), (-0.7, 0.75, 0.28)]) {
        final q = ctr + Offset(dx * s, dy * s);
        for (var k = 0; k < 5; k++) {
          final a = k * 2 * math.pi / 5;
          c.drawCircle(q + Offset(math.cos(a), math.sin(a)) * s * rr * 0.55, s * rr * 0.5, Paint()..color = Color.lerp(_p.red, const Color(0xFFFFFFFF), 0.55)!);
        }
        c.drawCircle(q, s * rr * 0.3, Paint()..color = _p.red);
      }
    case 2: // Yaz: güneş
      for (var k = 0; k < 16; k++) {
        final a = k * math.pi / 8;
        final d = Offset(math.cos(a), math.sin(a));
        final l = k.isEven ? 1.3 : 1.05;
        final tri = Path()
          ..moveTo(ctr.dx + d.dx * s * l, ctr.dy + d.dy * s * l)
          ..lineTo(ctr.dx + math.cos(a + 0.2) * s * 0.7, ctr.dy + math.sin(a + 0.2) * s * 0.7)
          ..lineTo(ctr.dx + math.cos(a - 0.2) * s * 0.7, ctr.dy + math.sin(a - 0.2) * s * 0.7)
          ..close();
        c.drawPath(tri, Paint()..color = k.isEven ? _p.gold : _p.goldLight);
      }
      c.drawCircle(ctr, s * 0.7, Paint()..shader = ui.Gradient.radial(ctr - Offset(s * 0.2, s * 0.2), s * 0.8, [_p.goldLight, _p.gold, Color.lerp(_p.gold, _p.redDark, 0.45)!], [0, 0.6, 1]));
    case 3: // Sonbahar: çınar yaprağı
      c.save();
      c.translate(ctr.dx, ctr.dy);
      c.rotate(0.35);
      final p = Path();
      const lobes = 5;
      for (var k = 0; k <= lobes * 2; k++) {
        final a = -math.pi / 2 + (k - lobes) * math.pi / lobes * 0.85;
        final rad = k.isEven ? s * 1.15 : s * 0.55;
        final pt = Offset(math.cos(a), math.sin(a)) * rad;
        if (k == 0) {
          p.moveTo(pt.dx, pt.dy);
        } else {
          p.lineTo(pt.dx, pt.dy);
        }
      }
      p.lineTo(0, s * 0.5);
      p.close();
      c.drawPath(p, Paint()..shader = ui.Gradient.linear(Offset(0, -s), Offset(0, s), [Color.lerp(_p.red, _p.gold, 0.45)!, _p.redDark]));
      final v = Paint()
        ..color = _p.redDark.withValues(alpha: 0.75)
        ..strokeWidth = s * 0.06;
      c.drawLine(Offset(0, s * 1.1), Offset(0, -s * 0.9), v);
      c.drawLine(Offset.zero, Offset(-s * 0.8, -s * 0.5), v);
      c.drawLine(Offset.zero, Offset(s * 0.8, -s * 0.5), v);
      c.restore();
    default: // Kış: kar tanesi
      final paint = Paint()
        ..shader = ui.Gradient.radial(ctr, s * 1.2, [Color.lerp(_p.blue, const Color(0xFFFFFFFF), 0.35)!, _p.blueDark])
        ..strokeWidth = s * 0.13
        ..strokeCap = StrokeCap.round;
      for (var k = 0; k < 6; k++) {
        final a = k * math.pi / 3;
        final d = Offset(math.cos(a), math.sin(a));
        c.drawLine(ctr, ctr + d * s * 1.2, paint);
        for (final t in [0.5, 0.85]) {
          final mid = ctr + d * s * t;
          for (final sg in [-1.0, 1.0]) {
            final b = a + sg * 0.75;
            c.drawLine(mid, mid + Offset(math.cos(b), math.sin(b)) * s * (0.42 - t * 0.2), paint);
          }
        }
      }
      c.drawCircle(ctr, s * 0.16, Paint()..color = _p.ivoryTop);
  }
  _text(c, '$n', Offset(r.right - r.width * 0.06, r.bottom - r.height * 0.08), _serif(r.height * 0.17, _p.inkSoft, weight: 700));
}

void _cornerIndex(Canvas c, Rect r, int f) {
  const suitLetter = {
    Suit.dots: '●', Suit.bamboo: '|', Suit.characters: '#', Suit.wind: '➤',
    Suit.dragon: '◆', Suit.flower: '✿', Suit.season: '☀',
  };
  final s = '${TileFace.rankOf(f)}${suitLetter[TileFace.suitOf(f)]}';
  final tp = TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: 'Nunito',
        fontSize: r.height * 0.14,
        color: _p.ink,
        fontWeight: FontWeight.w900,
        height: 1.0,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final pos = Offset(r.left + r.width * 0.055, r.top + r.height * 0.035);
  final bg = RRect.fromRectAndRadius(
    Rect.fromLTWH(pos.dx - 2.5, pos.dy - 1.5, tp.width + 5, tp.height + 3),
    const Radius.circular(4),
  );
  c.drawRRect(bg, Paint()..color = _p.ivoryTop.withValues(alpha: 0.82));
  tp.paint(c, pos);
}
