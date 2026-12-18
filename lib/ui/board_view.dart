import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart' show Icons;
import 'package:flutter/widgets.dart';
import 'package:flutter/gestures.dart';

import '../core/game.dart' show Special;
import 'board_3d.dart';
import 'board_controller.dart';
import 'tile_art.dart';

/// Tahtayı çizen ve girdiyi alan görünüm.
class BoardView extends StatefulWidget {
  final BoardController controller;
  final double dimBlocked;
  final bool cornerIndex;
  final bool highlightMatches;
  final TilePalette palette;

  const BoardView({
    super.key,
    required this.controller,
    this.dimBlocked = 0.32,
    this.cornerIndex = false,
    this.highlightMatches = false,
    this.palette = TilePalette.klasik,
  });

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  TileArt? _art;
  double _artRes = 0;
  bool _artCorner = false;
  TilePalette? _artPalette;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    widget.controller.requestTick = _ensureTicking;
    _ensureTicking();
  }

  @override
  void didUpdateWidget(BoardView old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      widget.controller.requestTick = _ensureTicking;
      _ensureTicking();
    }
  }

  void _ensureTicking() {
    if (!_ticker.isActive && mounted) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  void _onTick(Duration now) {
    final dt = _last == Duration.zero ? 1 / 60 : (now - _last).inMicroseconds / 1e6;
    _last = now;
    final c = widget.controller;
    c.tick(dt);
    if (!c.isAnimating) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _art?.dispose();
    super.dispose();
  }

  /// Taş görsellerini gerekli çözünürlükte hazırla.
  TileArt _artFor(double res) {
    final cur = _art;
    if (cur != null &&
        _artCorner == widget.cornerIndex &&
        _artPalette == widget.palette &&
        res <= _artRes * 1.15 &&
        res >= _artRes * 0.6) {
      return cur;
    }
    final q = (res * 4).ceilToDouble() / 4; // 0.25 adımlarla
    cur?.dispose();
    _artRes = q;
    _artCorner = widget.cornerIndex;
    _artPalette = widget.palette;
    return _art = TileArt(const TileMetrics(kW, kH, kDy, kDx), q,
        cornerIndex: widget.cornerIndex, palette: widget.palette);
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(builder: (context, cons) {
      final c = widget.controller;
      c.setViewSize(cons.biggest);
      final board = MouseRegion(
        onHover: (e) => c.hover(e.localPosition),
        onExit: (_) => c.hover(null),
        child: Listener(
          onPointerDown: (e) {
            _downPos = e.localPosition;
            _downKind = e.kind;
            if (e.kind == PointerDeviceKind.mouse && e.buttons == kSecondaryMouseButton) {
              c.undo();
            }
          },
          onPointerCancel: (_) => c.dragCancel(),
          // Fare tekerleği: imlecin altındaki noktaya yakınlaş/uzaklaş
          onPointerSignal: (e) {
            if (e is PointerScrollEvent) {
              c.zoomAt(e.localPosition, c.userZoom * (e.scrollDelta.dy > 0 ? 0.88 : 1.14));
            }
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              if (c.game.trayMode &&
                  !c.zoomed &&
                  !c.active3d &&
                  vitaTrayRect(cons.biggest).contains(d.localPosition)) {
                return;
              }
              c.tapAt(d.localPosition);
            },
            // Dokunmatikte basılı tut: parmağın altındaki taşlar büyüteçte
            // (parmağın üstünde) görünür; bırakınca kapanır, seçim yapmaz.
            onLongPressStart: (d) {
              if (_downKind != PointerDeviceKind.touch || c.active3d) return;
              c.dragCancel();
              HapticFeedback.selectionClick();
              setState(() => _lens = d.localPosition);
            },
            onLongPressMoveUpdate: (d) {
              if (_lens != null) setState(() => _lens = d.localPosition);
            },
            onLongPressEnd: (_) {
              if (_lens != null) setState(() => _lens = null);
            },
            onLongPressCancel: () {
              if (_lens != null) setState(() => _lens = null);
            },
            onScaleStart: (d) {
              _startZoom = c.userZoom;
              _lastFocal = d.localFocalPoint;
              if (d.pointerCount == 1 &&
                  !c.active3d &&
                  !c.zoomed &&
                  !(c.game.trayMode && vitaTrayRect(cons.biggest).contains(_downPos ?? d.localFocalPoint))) {
                c.dragStart(_downPos ?? d.localFocalPoint);
              }
            },
            onScaleEnd: (d) {
              if (c.dragSource != null) {
                c.dragEnd();
              } else if (c.mode3d && d.pointerCount <= 1) {
                c.orbitFling(d.velocity.pixelsPerSecond);
              }
            },
            onScaleUpdate: (d) {
              final delta = d.localFocalPoint - _lastFocal;
              _lastFocal = d.localFocalPoint;
              if (d.pointerCount >= 2 && (!c.game.trayMode || c.zoomed || c.mode3d)) {
                // İki parmak: 3B görünümde, yakınlaştırılmış modda veya klasik modda yakınlaş/gez.
                // 2B 5-taş yuvalı modda iki başparmakla hızlı taş seçerken yanlışlıkla yakınlaşıp
                // üst sıranın ahşap yuvanın altına kaymasını önler.
                c.dragCancel();
                c.zoomAt(d.localFocalPoint, _startZoom * d.scale);
                c.panBy(delta);
              } else if (d.pointerCount >= 2) {
                c.dragCancel();
              } else if (c.mode3d) {
                c.dragCancel();
                c.orbit(delta);
              } else if (c.zoomed) {
                c.dragCancel();
                c.panBy(delta);
              } else {
                c.dragUpdate(d.localFocalPoint);
              }
            },
            child: RepaintBoundary(
              child: CustomPaint(
                size: cons.biggest,
                painter: _BoardPainter(
                  c,
                  (sc) => _artFor(dpr * sc),
                  widget.dimBlocked,
                  widget.highlightMatches,
                ),
              ),
            ),
          ),
        ),
      );
      final lens = _lens;
      // Tahta hep aynı Stack içinde kalır: büyüteç açılıp kapanırken dokunma
      // tanıyıcı yeniden kurulmasın (yoksa parmak kalkınca kapanma gelmez).
      if (lens == null) return Stack(children: [board]);
      // Büyüteç parmağın 100 px üstünde; ekranın üstüne taşarsa aşağı iner
      // ve odak noktası yine parmağın altında kalır.
      const r = 78.0, lift = 104.0;
      final center = Offset(
        lens.dx.clamp(r, math.max(r, cons.maxWidth - r)),
        math.max(r, lens.dy - lift),
      );
      return Stack(children: [
        board,
        Positioned(
          left: center.dx - r,
          top: center.dy - r,
          child: IgnorePointer(
            child: RawMagnifier(
              size: const Size(r * 2, r * 2),
              magnificationScale: 2.0,
              focalPointOffset: lens - center,
              decoration: const MagnifierDecoration(
                shape: CircleBorder(side: BorderSide(color: Color(0xFFE2A93B), width: 3)),
                shadows: [BoxShadow(color: Color(0x66000000), blurRadius: 14, offset: Offset(0, 6))],
              ),
            ),
          ),
        ),
      ]);
    });
  }

  Offset? _lens;
  PointerDeviceKind? _downKind;
  double _startZoom = 1;
  Offset _lastFocal = Offset.zero;
  Offset? _downPos;
}

class _BoardPainter extends CustomPainter {
  final BoardController c;
  final TileArt Function(double scale) art;
  final double dim;
  final bool highlightMatches;

  _BoardPainter(this.c, this.art, this.dim, this.highlightMatches) : super(repaint: c);

  static final _imgPaint = Paint()..filterQuality = FilterQuality.medium;

  @override
  void paint(Canvas canvas, Size size) {
    if (c.view.isEmpty) return;
    if (c.active3d) {
      final pulse = 0.5 + 0.5 * math.sin(c.time * 5.5);
      final cam = buildCam(c, size);
      // Yüz görselleri 3B'deki gerçek taş boyutuna göre (yakın taşlar için pay)
      final a = art(cam.k * 1.25);
      canvas.save();
      if (c.shakeAmp > 0) {
        canvas.translate(math.sin(c.time * 83) * c.shakeAmp * 0.6, math.cos(c.time * 71) * c.shakeAmp * 0.4);
      }
      paint3d(canvas, size, c, a, dim, pulse, cam);
      // Efektler taşların üst seviyesindeki düzlemde
      var maxZ = 0;
      for (final s in c.geo.layout.slots) {
        if (s.z > maxZ) maxZ = s.z;
      }
      canvas.transform(cam.planeMatrix((maxZ + 1) * kT * 0.6));
      _paintEffects(canvas, a, pulse, flyers: false);
      canvas.restore();
      if (c.game.trayMode) _paintWoodenTray(canvas, size, a, pulse);
      return;
    }
    final a = art(c.scale);
    final s = c.scale;
    final board = c.board;
    final center = c.view.center;
    final pulse = 0.5 + 0.5 * math.sin(c.time * 5.5);

    canvas.save();
    if (c.game.trayMode) {
      final trayBottom = vitaTrayRect(size).bottom;
      if (trayBottom > 0 && trayBottom < size.height) {
        canvas.clipRect(Rect.fromLTRB(0, trayBottom + 2, size.width, size.height));
      }
    }
    canvas.scale(s);
    canvas.translate(-c.view.left, -c.view.top);

    // Büyük kombolarda ekran sarsıntısı
    if (c.shakeAmp > 0) {
      canvas.translate(math.sin(c.time * 83) * c.shakeAmp, math.cos(c.time * 71) * c.shakeAmp * 0.7);
    }

    for (final i in c.drawOrder) {
      if (!board.present[i]) continue;
      final v = c.vis[i];
      if (v.appear <= 0 || v.hidden) continue;
      var pos = c.slotPos(i);
      var alpha = 1.0;
      var sc = 1.0;
      var flipX = 1.0;
      var showBack = false;

      // Dağıtım: sırtı üstte düşer (0..0.55), sonra dönerek yüzünü gösterir.
      if (v.appear < 1) {
        final land = (v.appear / 0.55).clamp(0.0, 1.0);
        final e = Curves.easeOutBack.transform(land);
        pos = pos + Offset(0, -(1 - e) * 220);
        alpha = Curves.easeOut.transform(land);
        sc = 0.8 + 0.2 * e;
        if (v.appear < 0.55) {
          showBack = true;
        } else {
          final f = (v.appear - 0.55) / 0.45;
          flipX = math.cos(f * math.pi).abs();
          showBack = f < 0.5;
          pos = pos + Offset(0, -math.sin(f * math.pi) * 22);
        }
      }
      // Yaylanma (seçim ve açılma)
      if (v.pop > 0 && v.pop <= BoardController.popDur) {
        final k = 1 - v.pop / BoardController.popDur;
        sc *= 1 + 0.11 * math.sin(k * math.pi * 2.2) * math.pow(1 - k, 1.6);
        pos = pos + Offset(0, -math.sin(k * math.pi) * 10 * (1 - k));
      }
      // Karıştırma: merkeze sarmal toplan, dağıl
      if (c.shuffleT >= 0) {
        final h = ((i * 2654435761) & 0xFFFF) / 0xFFFF;
        final g = center - const Offset(kW / 2, kH / 2) +
            Offset(math.cos(h * 6.28 + c.shuffleT * 6), math.sin(h * 6.28 + c.shuffleT * 6)) * kW * 0.7;
        if (c.shuffleT < 0.42) {
          pos = Offset.lerp(pos, g, Curves.easeInCubic.transform(c.shuffleT / 0.42))!;
        } else {
          pos = Offset.lerp(g, pos, Curves.easeOutBack.transform((c.shuffleT - 0.42) / 0.58))!;
        }
        final mid = 1 - (c.shuffleT - 0.42).abs() / 0.42;
        if (mid > 0) {
          flipX = math.cos(mid.clamp(0.0, 1.0) * math.pi / 2).abs().clamp(0.05, 1.0);
          showBack = mid > 0.75;
        }
      }
      // Gizemli taş: kapalıyken sırtı görünür, açılırken döner
      var mysteryBack = c.isHiddenMystery(i);
      if (!mysteryBack && v.reveal < 1 && v.reveal > -1 && c.game.specialOf(i) == Special.mystery) {
        final f = v.reveal.clamp(0.0, 1.0);
        flipX *= math.cos(f * math.pi).abs().clamp(0.04, 1.0);
        mysteryBack = f < 0.5;
        sc *= 1 + 0.12 * math.sin(f * math.pi);
      }
      if (mysteryBack) showBack = true;
      // İpucu: taşlar ritimle zıplar
      if (v.hint) {
        final b = (math.sin((c.time - c.hintStart) * 7)).abs();
        pos = pos + Offset(0, -b * 16);
        sc *= 1 + 0.04 * b;
      }
      // Kaldırma ve titreme
      pos = pos + Offset(-1.5, -7) * v.lift;
      if (v.shake > 0) {
        pos = pos + Offset(math.sin(v.shake * 70) * 5 * (v.shake / 0.26), 0);
      }

      canvas.save();
      if (sc != 1 || flipX != 1) {
        final ctr = pos + const Offset(kW / 2, kH / 2);
        canvas.translate(ctr.dx, ctr.dy);
        canvas.scale(sc * flipX, sc);
        canvas.translate(-ctr.dx, -ctr.dy);
      }
      final p = _imgPaint;
      final z = c.geo.layout.slots[i].z;
      // Üst katmandaki taşlar alttaki beyaz taşların üzerine 360° temas gölgesi
      // ve aşağı-sağa güçlü 3B yükseklik gölgesi düşürür.
      final shadowAlpha = z == 0 && v.lift < 0.02
          ? 0.52
          : (0.88 + 0.12 * v.lift).clamp(0.0, 1.0);
      final shadowDx = (z > 0 ? 2.0 + math.min(z, 4) * 0.6 : 0.0) + v.lift * 2.5;
      final shadowDy = (z == 0 ? 1.5 : 3.5 + math.min(z, 4) * 1.5) + v.lift * 6.5;
      p.color = Color.fromRGBO(255, 255, 255, alpha * shadowAlpha);
      _drawImg(
        canvas,
        a.shadow,
        Rect.fromLTWH(
          pos.dx - 20 + shadowDx,
          pos.dy - 20 + shadowDy,
          kW + kDx + 40,
          kH + kDy + 44,
        ),
        p,
      );
      p.color = Color.fromRGBO(255, 255, 255, alpha);
      final bodyRect = Rect.fromLTWH(pos.dx, pos.dy, kW + kDx, kH + kDy);
      _drawImg(canvas, a.body, bodyRect, p);
      final faceRect = Rect.fromLTWH(pos.dx, pos.dy, kW, kH);
      _drawImg(canvas, showBack ? a.back : a.face(c.shownFaces[i]), faceRect, p);

      final innerFace = faceRect.deflate(1.4);
      final top = RRect.fromRectAndRadius(innerFace, const Radius.circular(kW * 0.115));
      // Hafıza modunda "?" yalnız oynanabilir (serbest) taşlarda: hangisini
      // çevirebileceğin bir bakışta görünsün.
      if (mysteryBack && (!c.memory || board.isFree(i))) {
        final q = TextPainter(
          text: const TextSpan(
              text: '?',
              style: TextStyle(fontFamily: 'Fraunces', fontSize: 64, color: Color(0xFFFFE9A8), fontWeight: FontWeight.w900)),
          textDirection: TextDirection.ltr,
        )..layout();
        q.paint(canvas, faceRect.center - Offset(q.width / 2, q.height / 2));
      }
      if (!showBack && board.ice.contains(i) && board.isFrozen(i)) _iceOverlay(canvas, top, i);
      if (!showBack && board.locks.contains(i) && board.isLocked(i)) _lockOverlay(canvas, top);
      if (!showBack && c.game.specialOf(i) == Special.key) {
        _glow(canvas, top, const Color(0xFFFFC94A), 0.55 + 0.25 * pulse);
        _keyBadge(canvas, faceRect.topRight + const Offset(-15, 15));
      }
      final sp = c.game.specialOf(i);
      if (!showBack && sp == Special.gold) {
        canvas.drawRRect(top.deflate(1.5), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = const Color(0xFFFFC94A));
        canvas.drawRRect(top, Paint()..color = const Color(0x22FFD54F));
        _coinBadge(canvas, faceRect.topRight + const Offset(-14, 14));
      } else if (!showBack && sp == Special.gift) {
        _giftBadge(canvas, faceRect.topRight + const Offset(-14, 14));
      }
      final free = board.isFree(i);
      if (!free && showBack && c.memory) {
        canvas.drawRRect(top, Paint()..color = Color.fromRGBO(6, 24, 18, 0.42 * alpha));
      }
      if (!free && !showBack) {
        // Altta kalan taşlar kirli koyu gri olmaz; temiz serin-porselen gölge tonuyla
        // üstteki parlak beyaz taşlardan doğal 3B katman farkıyla ayrılır.
        final baseShade = (0.14 + dim * 0.45).clamp(0.10, 0.28) * alpha;
        canvas.drawRRect(top, Paint()..color = Color.fromRGBO(142, 168, 160, baseShade));
      }
      // Parıltı: üst yüzden çapraz geçen ışık bandı
      if (v.glint >= 0 && v.glintDelay <= 0 && !showBack) {
        canvas.save();
        canvas.clipRRect(top);
        final gx = pos.dx - kW * 0.6 + v.glint * kW * 1.9;
        canvas.translate(gx, pos.dy + kH / 2);
        canvas.rotate(0.45);
        final pg = Paint()
          ..filterQuality = FilterQuality.medium
          ..blendMode = BlendMode.plus
          ..color = Color.fromRGBO(255, 255, 255, 0.55 * math.sin(v.glint * math.pi));
        _drawImg(canvas, a.shine, Rect.fromCenter(center: Offset.zero, width: kW * 0.6, height: kH * 1.8), pg);
        canvas.restore();
      }
      final activeSel = c.dragSource ?? c.game.selected;
      final isSelected = c.game.selected == i || c.dragSource == i;
      final isDragTarget = c.dragSource != null && c.dragTarget == i;
      if (isSelected) {
        canvas.drawRRect(
          top,
          Paint()..color = Color.fromRGBO(255, 213, 79, (0.20 + 0.08 * pulse) * alpha),
        );
        _glow(canvas, top, const Color(0xFFFFD54F), 0.72 + 0.25 * pulse);
        final edge = faceRect.deflate(4.5);
        paintSelectionCorners(canvas, [edge.topLeft, edge.topRight, edge.bottomRight, edge.bottomLeft], 4.2);
      } else if (isDragTarget) {
        final ok = board.canMatch(c.dragSource!, i);
        canvas.drawRRect(
          top,
          Paint()..color = (ok ? const Color(0x3666DDB1) : const Color(0x28FF7043)),
        );
        _glow(canvas, top, ok ? const Color(0xFF66DDB1) : const Color(0xFFFF7043), 0.85);
      } else if (v.hint) {
        canvas.drawRRect(top, Paint()..color = Color.fromRGBO(102, 221, 177, (0.14 + 0.08 * pulse) * alpha));
        canvas.drawRRect(top.deflate(2), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..color = const Color(0xFF66DDB1));
      } else if (highlightMatches &&
          !showBack &&
          free &&
          activeSel != null &&
          activeSel != i &&
          !c.isHiddenMystery(activeSel) &&
          board.canMatch(activeSel, i)) {
        canvas.drawRRect(
          top,
          Paint()..color = Color.fromRGBO(102, 221, 177, (0.12 + 0.06 * pulse) * alpha),
        );
        canvas.drawRRect(
          top.deflate(1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2
            ..color = Color.fromRGBO(102, 221, 177, (0.7 + 0.25 * pulse) * alpha),
        );
      } else if (c.focused == i) {
        // Klavye odağı: altın çerçeve (seçimin yeşim rengiyle karışmaz).
        canvas.drawRRect(top, Paint()..color = const Color(0x22FFD98A));
        canvas.drawRRect(
          top.deflate(1.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = const Color(0xFFE2A93B),
        );
      } else if (c.hovered == i) {
        canvas.drawRRect(top, Paint()..color = const Color(0x18FFFFFF));
      }
      final lc = c.lantern[i];
      if (lc != null && !showBack) {
        final left = (c.lanternUntil - c.time).clamp(0.0, 1.0);
        canvas.drawRRect(top, Paint()..color = lc.withValues(alpha: 0.22 * left));
        _glow(canvas, top.inflate(1), lc, (0.75 + 0.25 * pulse) * left);
      }
      if (v.flash > 0) {
        final f = (math.sin(v.flash * 20) * 0.5 + 0.5) * (v.flash / 0.9);
        _glow(canvas, top, const Color(0xFFFF8F00), f);
      }
      canvas.restore();
    }
    canvas.restore();

    canvas.save();
    canvas.scale(s);
    canvas.translate(-c.view.left, -c.view.top);
    if (c.shakeAmp > 0) {
      canvas.translate(math.sin(c.time * 83) * c.shakeAmp, math.cos(c.time * 71) * c.shakeAmp * 0.7);
    }
    _paintEffects(canvas, a, pulse, flyers: true);
    canvas.restore();
    if (c.game.trayMode) _paintWoodenTray(canvas, size, a, pulse);
  }

  /// Vita Mahjong tarzı üstte 5 gözlü oymalı ahşap taş yuvası ve uçan taşları.
  void _paintWoodenTray(Canvas canvas, Size size, TileArt a, double pulse) {
    final tr = vitaTrayRect(size);
    if (tr.isEmpty) return;
    final outer = RRect.fromRectAndRadius(tr, const Radius.circular(11));
    final inner = RRect.fromRectAndRadius(tr.deflate(4.5), const Radius.circular(7.5));

    // Masaya düşen yumuşak ahşap gölgesi
    canvas.drawRRect(
      outer.shift(const Offset(0, 4)),
      Paint()
        ..color = const Color(0x6600180E)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    // Dış ceviz/maun çerçeve
    canvas.drawRRect(
      outer,
      Paint()
        ..shader = ui.Gradient.linear(
          tr.topCenter,
          tr.bottomCenter,
          const [Color(0xFFB3743C), Color(0xFF8A5122), Color(0xFF6B3C17)],
          const [0.0, 0.55, 1.0],
        ),
    );
    canvas.drawRRect(
      outer.deflate(0.8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0x48FFE0B2),
    );
    // İç oyuk koyu ahşap hazne
    canvas.drawRRect(
      inner,
      Paint()
        ..shader = ui.Gradient.linear(
          inner.outerRect.topCenter,
          inner.outerRect.bottomCenter,
          const [Color(0xFF3A180B), Color(0xFF4D2312)],
        ),
    );

    final cap = c.game.tray.length;
    final slotW = (tr.width - 24) / 5;
    // 5 göz ayırıcı çizgileri
    for (var k = 1; k < 5; k++) {
      final x = tr.left + 12 + k * slotW;
      canvas.drawLine(
        Offset(x - 0.6, inner.top + 4),
        Offset(x - 0.6, inner.bottom - 4),
        Paint()
          ..color = const Color(0x88260E05)
          ..strokeWidth = 1.0,
      );
      canvas.drawLine(
        Offset(x + 0.5, inner.top + 4),
        Offset(x + 0.5, inner.bottom - 4),
        Paint()
          ..color = const Color(0x389E6334)
          ..strokeWidth = 1.0,
      );
    }
    // 4 göz dolup son 1 hak kaldığında son gözde zarif uyarı ışıması
    if (cap == 4) {
      final lastSlot = RRect.fromRectAndRadius(
        vitaTraySlotRect(size, 4).inflate(1),
        const Radius.circular(6),
      );
      canvas.drawRRect(
        lastSlot,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..color = Color.fromRGBO(255, 183, 77, 0.45 + 0.4 * pulse),
      );
    }

    final flyingSlots = {for (final f in c.trayFlyers) f.slot};
    final hp = c.hintPair;
    final lanternLeft = (c.lanternUntil - c.time).clamp(0.0, 1.0);
    for (var idx = 0; idx < c.game.tray.length; idx++) {
      final slot = c.game.tray[idx];
      if (flyingSlots.contains(slot)) continue;
      final base = vitaTraySlotRect(size, idx);
      final x = c.traySlotX[slot] ?? base.left;
      final dst = Rect.fromLTWH(x, base.top, base.width, base.height);
      _drawTrayTile(
        canvas,
        a,
        c.shownFaces[slot],
        dst,
        highlight: hp != null && (hp.$1 == slot || hp.$2 == slot),
        lanternColor: lanternLeft > 0 ? c.trayLantern[slot] : null,
        lanternAlpha: lanternLeft,
        pulse: pulse,
      );
    }

    // Tahtadan ahşap yuvaya uçmakta olan taşlar
    for (final tf in c.trayFlyers) {
      final to = vitaTraySlotRect(size, tf.targetIndex.clamp(0, 4));
      final u = Curves.easeOutCubic.transform(tf.t.clamp(0.0, 1.0));
      final r = Rect.lerp(tf.fromView, to, u)!
          .shift(Offset(0, -math.sin(u * math.pi) * 24));
      _drawTrayTile(canvas, a, tf.face, r, highlight: false, pulse: pulse);
    }
  }

  void _drawTrayTile(
    Canvas canvas,
    TileArt a,
    int face,
    Rect top, {
    required bool highlight,
    Color? lanternColor,
    double lanternAlpha = 0,
    required double pulse,
  }) {
    final sc = top.width / kW;
    final dx = kDx * sc;
    final dy = kDy * sc;
    final p = _imgPaint..color = const Color(0xFFFFFFFF);
    _drawImg(
      canvas,
      a.shadow,
      Rect.fromLTWH(top.left - 18 * sc, top.top - 16 * sc, top.width + dx + 40 * sc, top.height + dy + 44 * sc),
      p,
    );
    _drawImg(canvas, a.body, Rect.fromLTWH(top.left, top.top, top.width + dx, top.height + dy), p);
    _drawImg(canvas, a.face(face), top, p);
    if (highlight) {
      final rr = RRect.fromRectAndRadius(top, Radius.circular(top.width * 0.108));
      _glow(canvas, rr, const Color(0xFF66DDB1), 0.7 + 0.3 * pulse);
    } else if (lanternColor != null && lanternAlpha > 0) {
      final rr = RRect.fromRectAndRadius(top, Radius.circular(top.width * 0.108));
      canvas.drawRRect(rr, Paint()..color = lanternColor.withValues(alpha: 0.20 * lanternAlpha));
      _glow(canvas, rr, lanternColor, (0.75 + 0.25 * pulse) * lanternAlpha);
    }
  }

  /// Tahta koordinatındaki efektler (ipucu yayı, öğretici, uçuşlar, şimşek,
  /// havai fişek, halka, parçacık, yazılar).
  void _paintEffects(Canvas canvas, TileArt a, double pulse, {required bool flyers}) {
    final board = c.board;
    // İpucu: iki taş arasında akan ışık yayı (yuvadaki taşla tahta taşı arası dahil)
    final hp = c.hintPair;
    final hp1Ok = hp != null && (board.present[hp.$1] || c.game.tray.contains(hp.$1));
    final hp2Ok = hp != null && (board.present[hp.$2] || c.game.tray.contains(hp.$2));
    if (hp != null && hp1Ok && hp2Ok && hp.$1 != hp.$2) {
      final t = c.time - c.hintStart;
      Offset centerOf(int s) {
        final ti = c.game.tray.indexOf(s);
        if (ti >= 0 && !c.viewSize.isEmpty) {
          return c.toBoard(vitaTraySlotRect(c.viewSize, ti).center);
        }
        return c.slotRect(s).center;
      }
      final pa = centerOf(hp.$1), pb = centerOf(hp.$2);
      // Yay, iki taşı birleştiren doğruya dik yönde (üst/sol tarafa) kıvrılır.
      final d = pb - pa;
      var nrm = Offset(d.dy, -d.dx) / math.max(1.0, d.distance);
      if (nrm.dy > 0 || (nrm.dy == 0 && nrm.dx > 0)) nrm = -nrm;
      final ctrl = Offset.lerp(pa, pb, 0.5)! + nrm * math.max(kW * 2.8, d.distance * 0.7);
      Offset at(double u) {
        final w = 1 - u;
        return pa * (w * w) + ctrl * (2 * w * u) + pb * (u * u);
      }
      final appear = math.min(1.0, t / 0.35);
      final path = Path()..moveTo(pa.dx, pa.dy);
      for (var k = 1; k <= 30; k++) {
        final q = at(k / 30 * appear);
        path.lineTo(q.dx, q.dy);
      }
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x339BF0D4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xCCD8FFF0));
      // Yol boyunca akan ışık boncukları (iki yönlü)
      for (var k = 0; k < 6; k++) {
        final u = ((t * 0.7 + k / 6) % 1) * appear;
        final q = at(u);
        final r = 7 + 3 * math.sin(t * 8 + k);
        canvas.drawCircle(q, r * 1.8, Paint()..color = const Color(0x409BF0D4));
        canvas.drawCircle(q, r * 0.7, Paint()..color = const Color(0xFFFFFFFF));
      }
      // Taşların çevresinde yayılan halkalar
      for (final p in [pa, pb]) {
        final e = (t * 1.2) % 1;
        canvas.drawCircle(p, 40 + e * 90, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6 * (1 - e) + 1
          ..color = Color.fromRGBO(155, 240, 212, 0.7 * (1 - e)));
      }
    }

    // Öğretici el: önce bir taşa, sonra eşine dokunur
    final tp0 = c.tutorialPair;
    if (tp0 != null && board.present[tp0.$1] && board.present[tp0.$2]) {
      final t = (c.time - c.tutorialStart) % 2.4;
      final pa = c.slotRect(tp0.$1).center, pb = c.slotRect(tp0.$2).center;
      Offset at;
      double press = 0;
      if (t < 0.5) {
        at = Offset.lerp(pb, pa, Curves.easeInOutCubic.transform(t / 0.5))!;
      } else if (t < 1.0) {
        at = pa;
        press = math.sin((t - 0.5) / 0.5 * math.pi);
      } else if (t < 1.5) {
        at = Offset.lerp(pa, pb, Curves.easeInOutCubic.transform((t - 1.0) / 0.5))!;
      } else if (t < 2.0) {
        at = pb;
        press = math.sin((t - 1.5) / 0.5 * math.pi);
      } else {
        at = pb;
      }
      for (final p in [pa, pb]) {
        _glow(canvas, RRect.fromRectAndRadius(Rect.fromCenter(center: p, width: kW, height: kH), const Radius.circular(13)),
            const Color(0xFFFFE082), 0.6 + 0.4 * pulse);
      }
      if (press > 0) {
        canvas.drawCircle(at, 30 + press * 40, Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6
          ..color = Color.fromRGBO(255, 255, 255, 0.8 * press));
      }
      final hand = TextPainter(
        text: TextSpan(
          text: String.fromCharCode(Icons.touch_app.codePoint),
          style: TextStyle(
            fontFamily: Icons.touch_app.fontFamily,
            package: Icons.touch_app.fontPackage,
            fontSize: 110 - press * 14,
            color: const Color(0xFFFFFFFF),
            shadows: const [Shadow(color: Color(0xAA000000), blurRadius: 12, offset: Offset(4, 6))],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      hand.paint(canvas, at + Offset(-hand.width * 0.38, -hand.height * 0.12 + press * 6));
    }

    // Sürükleyerek eşleştirme: başlangıç taşından parmağa / hedef taşa ışık bağı
    final dSrc = c.dragSource;
    final dPos = c.dragPos;
    if (dSrc != null && dPos != null && board.present[dSrc]) {
      final pa = c.slotRect(dSrc).center;
      final dDst = c.dragTarget;
      final matched = dDst != null && board.canMatch(dSrc, dDst);
      final pb = matched ? c.slotRect(dDst).center : dPos;
      if ((pb - pa).distance > 12) {
        final col = matched ? const Color(0xFF66DDB1) : const Color(0xFFFFD54F);
        canvas.drawLine(
          pa,
          pb,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 12
            ..strokeCap = StrokeCap.round
            ..color = col.withValues(alpha: 0.28)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        canvas.drawLine(
          pa,
          pb,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4.2
            ..strokeCap = StrokeCap.round
            ..color = col.withValues(alpha: 0.9),
        );
        canvas.drawCircle(pb, matched ? 13 : 9, Paint()..color = col.withValues(alpha: 0.35));
        canvas.drawCircle(pb, matched ? 6 : 4.5, Paint()..color = const Color(0xFFFFFFFF));
      }
    }

    // Eşleşen taşların uçuşu
    if (flyers) {
      for (final f in c.flyers) {
        _drawFlyer(canvas, a, f);
      }
    }

    // Yıldırımlar
    for (final b in c.bolts) {
      final grow = (b.t / 0.25).clamp(0.0, 1.0);
      final fade = b.t < 0.4 ? 1.0 : 1 - (b.t - 0.4) / 0.6;
      final n = (b.points.length * grow).ceil().clamp(2, b.points.length);
      final path = Path()..moveTo(b.points[0].dx, b.points[0].dy);
      for (var k = 1; k < n; k++) {
        path.lineTo(b.points[k].dx, b.points[k].dy);
      }
      final flicker = 0.7 + 0.3 * math.sin(c.time * 90);
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 26
        ..strokeJoin = StrokeJoin.round
        ..color = Color.fromRGBO(255, 230, 120, 0.35 * fade * flicker)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12));
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeJoin = StrokeJoin.round
        ..color = Color.fromRGBO(255, 240, 160, 0.9 * fade));
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeJoin = StrokeJoin.round
        ..color = Color.fromRGBO(255, 255, 255, fade));
      if (grow >= 1) {
        canvas.drawCircle(b.points.last, 60 * fade, Paint()
          ..color = Color.fromRGBO(255, 250, 200, 0.5 * fade)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20));
      }
    }

    _paintFireworks(canvas);

    // Halkalar
    for (final r in c.rings) {
      final e = Curves.easeOutCubic.transform(r.t);
      canvas.drawCircle(
          r.p,
          20 + e * 150,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10 * (1 - e) + 1
            ..color = r.color.withValues(alpha: (1 - e) * 0.85));
    }

    // Parçacıklar
    final pp = Paint()..blendMode = BlendMode.srcOver;
    for (final q in c.particles) {
      final life = (q.life / q.maxLife).clamp(0.0, 1.0);
      pp.color = q.color.withValues(alpha: math.min(1.0, life * 1.6));
      final sz = q.size * (q.shape == 2 ? 1 : (0.4 + 0.6 * life));
      switch (q.shape) {
        case 0:
          canvas.drawCircle(q.p, sz / 2, pp);
        case 1:
          canvas.save();
          canvas.translate(q.p.dx, q.p.dy);
          canvas.rotate(q.angle);
          canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: sz * 0.6, height: sz * 1.4), pp);
          canvas.restore();
        default:
          canvas.save();
          canvas.translate(q.p.dx, q.p.dy);
          canvas.rotate(q.angle);
          canvas.scale(1, math.cos(q.angle * 1.7).abs() * 0.8 + 0.2);
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromCenter(center: Offset.zero, width: sz, height: sz * 0.6),
                  Radius.circular(sz * 0.2)),
              pp);
          canvas.restore();
      }
    }

    // Kombo yazıları
    for (final t in c.texts) {
      final e = Curves.easeOutCubic.transform(t.t);
      final alpha = t.t < 0.7 ? 1.0 : (1 - (t.t - 0.7) / 0.3);
      final sc = t.t < 0.15 ? Curves.easeOutBack.transform(t.t / 0.15) : 1.0;
      final tp = TextPainter(
        text: TextSpan(
          text: t.text,
          style: TextStyle(
            fontSize: 36 * sc,
            fontWeight: FontWeight.w900,
            color: t.color.withValues(alpha: alpha),
            shadows: [
              Shadow(color: const Color(0xFF000000).withValues(alpha: 0.5 * alpha), blurRadius: 10, offset: const Offset(0, 4)),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, t.p + Offset(-tp.width / 2, -tp.height / 2 - e * 60));
    }

  }

  void _drawFlyer(Canvas canvas, TileArt a, Flyer f) {
    // Hareket izi: uçuş sırasında arkada soluklaşan iki hayalet
    if (!f.returning && f.t > 0.08 && f.t < 0.21) {
      for (final (dt, al) in [(0.035, 0.22), (0.018, 0.4)]) {
        final g = Flyer(f.slot, f.face, f.from, f.meet, f.side)..t = f.t - dt;
        _drawTile(canvas, a, f.face, c.flyerState(g), al, glowing: false);
      }
    }
    _drawTile(canvas, a, f.face, c.flyerState(f), 1, glowing: !f.returning && f.t >= 0.21);
  }

  void _drawTile(Canvas canvas, TileArt a, int face, (Offset, double, double) st, double mul, {required bool glowing}) {
    final (pos, sc, alpha0) = st;
    final alpha = alpha0 * mul;
    canvas.save();
    final ctr = pos + const Offset(kW / 2, kH / 2);
    canvas.translate(ctr.dx, ctr.dy);
    canvas.scale(sc);
    canvas.translate(-ctr.dx, -ctr.dy);
    final p = _imgPaint..color = Color.fromRGBO(255, 255, 255, alpha);
    if (mul >= 1) {
      _drawImg(canvas, a.shadow, Rect.fromLTWH(pos.dx - 16, pos.dy - 10, kW + kDx + 40, kH + kDy + 44), p);
    }
    _drawImg(canvas, a.body, Rect.fromLTWH(pos.dx, pos.dy, kW + kDx, kH + kDy), p);
    _drawImg(canvas, a.face(face), Rect.fromLTWH(pos.dx, pos.dy, kW, kH), p);
    if (glowing) {
      final top = RRect.fromRectAndRadius(Rect.fromLTWH(pos.dx, pos.dy, kW, kH), const Radius.circular(kW * 0.13));
      canvas.drawRRect(top, Paint()..color = Color.fromRGBO(255, 245, 200, alpha * 0.8));
    }
    canvas.restore();
  }

  /// Buz katmanı: soğuk, yarı saydam kaplama, köşelerde kırağı, çatlak çizgileri.
  void _iceOverlay(Canvas canvas, RRect top, int i) {
    canvas.drawRRect(top, Paint()..color = const Color(0x8CD6E9FA));
    canvas.drawRRect(top.deflate(2), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = const Color(0xCCFFFFFF));
    final r = top.outerRect;
    final crack = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = const Color(0xB3FFFFFF);
    final h = (i * 2654435761) & 0xFFFF;
    final p = Path()
      ..moveTo(r.left + r.width * (0.2 + (h % 7) / 30), r.top + 6)
      ..lineTo(r.left + r.width * 0.45, r.top + r.height * 0.35)
      ..lineTo(r.left + r.width * 0.3, r.top + r.height * 0.55)
      ..moveTo(r.left + r.width * 0.45, r.top + r.height * 0.35)
      ..lineTo(r.left + r.width * (0.75 + (h % 5) / 40), r.top + r.height * 0.5)
      ..lineTo(r.right - 6, r.top + r.height * 0.78);
    canvas.drawPath(p, crack);
    // kırağı köşeleri
    final frost = Paint()..color = const Color(0xCCF2F8FF);
    for (final o in [r.topLeft + const Offset(10, 10), r.bottomRight - const Offset(10, 10)]) {
      for (var k = 0; k < 6; k++) {
        final a = k * math.pi / 3;
        canvas.drawLine(o, o + Offset(math.cos(a), math.sin(a)) * 8, frost..strokeWidth = 2);
      }
    }
  }

  /// Gerçekçi havai fişekler: eklemeli ışık, izli kıvılcımlar, patlama aydınlığı.
  void _paintFireworks(Canvas canvas) {
    if (c.flashes.isEmpty && c.sparks.isEmpty && c.shells.isEmpty) return;
    for (final f in c.flashes) {
      final e = 1 - f.t;
      canvas.drawCircle(f.p, 140 + 260 * f.t, Paint()
        ..blendMode = BlendMode.plus
        ..color = f.color.withValues(alpha: 0.28 * e * e)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60));
      canvas.drawCircle(f.p, 22 * e + 4, Paint()
        ..blendMode = BlendMode.plus
        ..color = Color.fromRGBO(255, 255, 255, 0.55 * e * e * e)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    }
    final trailPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..blendMode = BlendMode.plus;
    final head = Paint()..blendMode = BlendMode.plus;
    for (final s in c.shells) {
      if (s.trail.length > 1) {
        final path = Path()..moveTo(s.p.dx, s.p.dy);
        for (final q in s.trail) {
          path.lineTo(q.dx, q.dy);
        }
        canvas.drawPath(path, trailPaint
          ..strokeWidth = 5
          ..color = const Color(0x66FFD9A0));
      }
      canvas.drawCircle(s.p, 6, head..color = const Color(0xFFFFF3D6));
    }
    for (final k in c.sparks) {
      final life = (k.life / k.maxLife).clamp(0.0, 1.0);
      final age = 1 - life;
      // Renk: sıcak beyaz → kendi rengi → kızıl köz
      final Color col;
      if (age < 0.15) {
        col = Color.lerp(const Color(0xFFFFFFFF), k.color, age / 0.15)!;
      } else if (life < 0.35) {
        col = Color.lerp(const Color(0xFFB0401A), k.color, life / 0.35)!;
      } else {
        col = k.color;
      }
      var alpha = math.min(1.0, life * 2.2);
      if (k.crackle && life < 0.4) alpha *= (c.time * 40 + k.p.dx).floor().isEven ? 1.0 : 0.15;
      if (k.trail.length > 1) {
        final path = Path()..moveTo(k.p.dx, k.p.dy);
        for (final q in k.trail) {
          path.lineTo(q.dx, q.dy);
        }
        canvas.drawPath(path, trailPaint
          ..strokeWidth = k.size * 0.8
          ..color = col.withValues(alpha: 0.45 * alpha));
      }
      canvas.drawCircle(k.p, k.size * (0.6 + 0.4 * life), head..color = col.withValues(alpha: alpha));
    }
  }

  /// Kilitli taş: koyu perde, çapraz zincir izi, ortada asma kilit.
  void _lockOverlay(Canvas canvas, RRect top) {
    canvas.drawRRect(top, Paint()..color = const Color(0x8816233A));
    final r = top.outerRect;
    final chain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = const Color(0xAAB8862E);
    canvas.drawLine(r.topLeft + const Offset(8, 8), r.bottomRight - const Offset(8, 8), chain);
    canvas.drawLine(r.topRight + const Offset(-8, 8), r.bottomLeft + const Offset(8, -8), chain);
    final c = r.center;
    canvas.drawArc(Rect.fromCenter(center: c + const Offset(0, -10), width: 30, height: 32), math.pi, math.pi, false, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = const Color(0xFFE2A93B));
    final body = RRect.fromRectAndRadius(Rect.fromCenter(center: c + const Offset(0, 8), width: 42, height: 32), const Radius.circular(6));
    canvas.drawRRect(body, Paint()..color = const Color(0xFFE2A93B));
    canvas.drawRRect(body, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFF8A6214));
    canvas.drawCircle(c + const Offset(0, 5), 4.5, Paint()..color = const Color(0xFF5A3A00));
    canvas.drawRect(Rect.fromCenter(center: c + const Offset(0, 12), width: 3.5, height: 9), Paint()..color = const Color(0xFF5A3A00));
  }

  void _keyBadge(Canvas canvas, Offset c) {
    canvas.drawCircle(c + const Offset(1.5, 2), 14, Paint()..color = const Color(0x55000000));
    canvas.drawCircle(c, 14, Paint()..color = const Color(0xFF16233A));
    canvas.drawCircle(c, 14, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFE2A93B));
    final g = Paint()..color = const Color(0xFFFFD98A);
    canvas.drawCircle(c + const Offset(-4, -3), 4.5, g);
    canvas.drawCircle(c + const Offset(-4, -3), 1.8, Paint()..color = const Color(0xFF16233A));
    canvas.drawRect(Rect.fromLTWH(c.dx - 1, c.dy - 4.5, 10, 3), g);
    canvas.drawRect(Rect.fromLTWH(c.dx + 5, c.dy - 2, 2.5, 4), g);
  }

  void _coinBadge(Canvas canvas, Offset c) {
    canvas.drawCircle(c + const Offset(1.5, 2), 13, Paint()..color = const Color(0x55000000));
    canvas.drawCircle(c, 13, Paint()..color = const Color(0xFFB8862E));
    canvas.drawCircle(c, 11, Paint()..color = const Color(0xFFFFC94A));
    canvas.drawCircle(c, 7, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFB8862E));
    canvas.drawCircle(c + const Offset(-4, -4), 2.5, Paint()..color = const Color(0xFFFFFFFF));
  }

  void _giftBadge(Canvas canvas, Offset c) {
    final box = Rect.fromCenter(center: c + const Offset(0, 2), width: 24, height: 20);
    canvas.drawRRect(RRect.fromRectAndRadius(box.shift(const Offset(1.5, 2)), const Radius.circular(4)),
        Paint()..color = const Color(0x55000000));
    canvas.drawRRect(RRect.fromRectAndRadius(box, const Radius.circular(4)), Paint()..color = const Color(0xFFE53935));
    final rib = Paint()..color = const Color(0xFFFFD54F);
    canvas.drawRect(Rect.fromCenter(center: box.center, width: 5, height: box.height), rib);
    canvas.drawRect(Rect.fromCenter(center: box.center, width: box.width, height: 4), rib);
    // fiyonk
    canvas.drawOval(Rect.fromCenter(center: box.topCenter + const Offset(-5, -3), width: 10, height: 7), rib);
    canvas.drawOval(Rect.fromCenter(center: box.topCenter + const Offset(5, -3), width: 10, height: 7), rib);
  }

  void _glow(Canvas canvas, RRect r, Color col, double k) {
    canvas.drawRRect(
        r.inflate(3),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 10
          ..color = col.withValues(alpha: 0.35 * k)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
    canvas.drawRRect(
        r.inflate(1),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = col.withValues(alpha: k));
  }

  void _drawImg(Canvas canvas, ui.Image img, Rect dst, Paint p) {
    canvas.drawImageRect(img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), dst, p);
  }

  @override
  bool shouldRepaint(_BoardPainter old) => true;
}
