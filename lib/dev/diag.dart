import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

/// Çizim ilkellerini sınayan sahne (YESIM_DIAG=1).
class DiagScene extends StatefulWidget {
  const DiagScene({super.key});
  @override
  State<DiagScene> createState() => _DiagSceneState();
}

class _DiagSceneState extends State<DiagScene> {
  ui.Image? img;
  @override
  void initState() {
    super.initState();
    final d = Uint8List(64 * 64 * 4);
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        final o = (y * 64 + x) * 4;
        d[o] = 255; d[o + 1] = 255; d[o + 2] = 255; d[o + 3] = (x * 4).clamp(0, 255);
      }
    }
    ui.decodeImageFromPixels(d, 64, 64, ui.PixelFormat.rgba8888, (i) => setState(() => img = i));
  }

  @override
  Widget build(BuildContext context) => CustomPaint(painter: _P(img), size: Size.infinite);
}

class _P extends CustomPainter {
  final ui.Image? img;
  _P(this.img);
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFF203040));
    const w = 280.0, h = 180.0;
    Rect cell(int i) => Rect.fromLTWH(20 + (i % 4) * (w + 20), 20 + (i ~/ 4) * (h + 40), w, h);
    // 0 doğrusal gradyan
    var r = cell(0);
    c.drawRect(r, Paint()..shader = ui.Gradient.linear(r.centerLeft, r.centerRight, [const Color(0xFFFF0000), const Color(0xFF0000FF)]));
    // 1 radyal gradyan
    r = cell(1);
    c.drawRect(r, Paint()..shader = ui.Gradient.radial(r.center, 90, [const Color(0xFFFFFFFF), const Color(0x00FFFFFF)]));
    // 2 bulanık daire
    r = cell(2);
    c.drawCircle(r.center, 50, Paint()..color = const Color(0xFFFFFFFF)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20));
    // 3 alfa görsel
    r = cell(3);
    if (img != null) c.drawImageRect(img!, const Rect.fromLTWH(0, 0, 64, 64), r, Paint());
    // 4 alfa görsel + modulate
    r = cell(4);
    if (img != null) {
      c.drawImageRect(img!, const Rect.fromLTWH(0, 0, 64, 64), r,
          Paint()..colorFilter = const ColorFilter.mode(Color(0x80FF8800), BlendMode.modulate));
    }
    // 5 yarı saydam renk
    r = cell(5);
    c.drawRect(r, Paint()..color = const Color(0x80FFFFFF));
    // 6 3 duraklı gradyan
    r = cell(6);
    c.drawRect(r, Paint()..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter,
        [const Color(0xFF00FF00), const Color(0xFF000000), const Color(0xFFFFFF00)], [0, 0.5, 1]));
    // 7 sweep
    r = cell(7);
    c.drawRect(r, Paint()..shader = ui.Gradient.sweep(r.center, [const Color(0xFFFF0000), const Color(0xFF00FF00), const Color(0xFFFF0000)]));
  }
  @override
  bool shouldRepaint(_P o) => o.img != img;
}
