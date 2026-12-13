import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import 'board_controller.dart' show kW, kH, kDx, kDy;
import 'tile_art.dart';

/// Menülerde tek bir gerçek taş çizer (oyundakiyle aynı görseller).
class TilePreview extends StatelessWidget {
  final int face;
  final double width;
  final TilePalette palette;
  final bool shadow;
  const TilePreview({super.key, required this.face, this.width = 48, this.palette = TilePalette.klasik, this.shadow = true});

  static final Map<String, TileArt> _cache = {};

  static TileArt artFor(TilePalette p, double res) {
    final q = (res * 2).ceilToDouble() / 2;
    final key = '${p.id}@$q';
    return _cache[key] ??= TileArt(const TileMetrics(kW, kH, kDy, kDx), q, palette: p);
  }

  @override
  Widget build(BuildContext context) {
    final s = width / kW;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final art = artFor(palette, dpr * s);
    return CustomPaint(
      size: Size((kW + kDx) * s, (kH + kDy) * s),
      painter: _P(art, face, s, shadow),
    );
  }
}

class _P extends CustomPainter {
  final TileArt art;
  final int face;
  final double s;
  final bool shadow;
  _P(this.art, this.face, this.s, this.shadow);

  static final _paint = Paint()..filterQuality = FilterQuality.medium;

  void _img(Canvas c, ui.Image i, Rect r) =>
      c.drawImageRect(i, Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble()), r, _paint);

  @override
  void paint(Canvas c, Size size) {
    c.scale(s);
    if (shadow) _img(c, art.shadow, const Rect.fromLTWH(-18, -16, kW + kDx + 40, kH + kDy + 44));
    _img(c, art.body, const Rect.fromLTWH(0, 0, kW + kDx, kH + kDy));
    _img(c, face < 0 ? art.back : art.face(face), const Rect.fromLTWH(0, 0, kW, kH));
  }

  @override
  bool shouldRepaint(_P o) => o.art != art || o.face != face || o.s != s;
}
