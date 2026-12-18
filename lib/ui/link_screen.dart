import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/sfx.dart';
import '../core/levels.dart';
import '../core/link.dart';
import '../core/rng.dart';
import '../state/progress.dart';
import '../state/quests.dart';
import 'board_controller.dart' show kW, kH;
import 'mode_widgets.dart';
import 'tile_art.dart';
import 'widgets.dart';
import 'jade_style.dart';

/// Bağla modu: eşleri en fazla iki dönüşlü çizgiyle birleştir.
class LinkScreen extends StatefulWidget {
  final int round;
  const LinkScreen({super.key, this.round = 0});

  @override
  State<LinkScreen> createState() => _LinkScreenState();
}

class _Line {
  final List<(int, int)> path;
  double t = 0;
  _Line(this.path);
}

class _Gone {
  final int face, x, y;
  double t = 0;
  _Gone(this.face, this.x, this.y);
}

class _LinkScreenState extends State<LinkScreen> with SingleTickerProviderStateMixin {
  late LinkGame g;
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  double _time = 0;
  final _rnd = math.Random();
  (int, int)? _sel;
  ((int, int), (int, int))? _hint;
  final List<_Line> _lines = [];
  final List<_Gone> _gone = [];
  final List<Spark2> _sparks = [];
  final List<(int, int, int, int, int)> _history = []; // x1,y1,x2,y2,yüz
  bool _won = false;
  String? _toast;
  Size _size = Size.zero;
  Progress get p => Progress.instance;
  late final TilePalette _pal = TilePalette.byId(p.tileSet);

  int get _w => (6 + widget.round ~/ 2).clamp(6, 8);
  int get _h => (8 + widget.round ~/ 2).clamp(8, 10);

  /// İstatistik için oyun süresi.
  final Stopwatch _clock = Stopwatch();

  @override
  void initState() {
    super.initState();
    g = LinkGame.generate(_w, _h, DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF,
        distinct: (10 + widget.round * 2).clamp(10, 30));
    _clock.start();
    p.recordStart('link');
    _kick();
  }

  void _kick() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
    if (mounted) setState(() {});
  }

  void _tick(Duration now) {
    final dt = _last == Duration.zero ? 1 / 60 : ((now - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = now;
    _time += dt;
    for (final l in _lines) {
      l.t += dt / 0.45;
    }
    _lines.removeWhere((l) => l.t >= 1);
    for (final o in _gone) {
      o.t += dt / 0.4;
    }
    _gone.removeWhere((o) => o.t >= 1);
    tickSparks(_sparks, dt);
    setState(() {});
    if (_lines.isEmpty && _gone.isEmpty && _sparks.isEmpty && _time > 1.5 && _sel == null && _hint == null) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // Izgara yerleşimi: dış kenarda yol için bir hücre pay
  late double _cw, _ch;
  late Offset _org;
  void _fit() {
    final cols = _w + 2, rows = _h + 2;
    final s = math.min(_size.width / (cols * kW), _size.height / (rows * kH));
    _cw = kW * s;
    _ch = kH * s;
    _org = Offset((_size.width - cols * _cw) / 2 + _cw, (_size.height - rows * _ch) / 2 + _ch);
  }

  Rect _cell(int x, int y) => Rect.fromLTWH(_org.dx + x * _cw, _org.dy + y * _ch, _cw * 0.96, _ch * 0.96);
  Offset _center(int x, int y) => _cell(x, y).center;

  void _tap(Offset pos) {
    if (_won) return;
    final x = ((pos.dx - _org.dx) / _cw).floor(), y = ((pos.dy - _org.dy) / _ch).floor();
    if (x < 0 || y < 0 || x >= _w || y >= _h || !g.filled(x, y)) return;
    _hint = null;
    final sel = _sel;
    if (sel == null || sel == (x, y)) {
      _sel = sel == (x, y) ? null : (x, y);
      Sfx.instance.select();
      _kick();
      return;
    }
    final path = g.connect(sel.$1, sel.$2, x, y);
    if (path == null) {
      _sel = (x, y);
      Sfx.instance.select();
      HapticFeedback.selectionClick();
      _kick();
      return;
    }
    final face = g.faceAt(x, y);
    g.remove(sel.$1, sel.$2, x, y);
    _history.add((sel.$1, sel.$2, x, y, face));
    _lines.add(_Line(path));
    _gone
      ..add(_Gone(face, sel.$1, sel.$2))
      ..add(_Gone(face, x, y));
    burst(_sparks, _center(sel.$1, sel.$2), _rnd, n: 16);
    burst(_sparks, _center(x, y), _rnd, n: 16);
    _sel = null;
    Sfx.instance.match(1);
    HapticFeedback.mediumImpact();
    questBump('matches');
    if (g.won) {
      _won = true;
      p.update((p) {
        p.linkWins++;
        p.recordWin('link', _clock.elapsedMilliseconds / 1000);
        p.jade += 15 * (Progress.festival ? 2 : 1);
      });
      questBump('wins');
      Future<void>.delayed(const Duration(milliseconds: 600), Sfx.instance.win);
    } else if (g.findMove() == null) {
      // Çıkmaz: kendiliğinden karıştır
      Future<void>.delayed(const Duration(milliseconds: 500), () {
        if (!mounted) return;
        var guard = 0;
        do {
          g.shuffle(Rng(_rnd.nextInt(1 << 30)));
        } while (g.findMove() == null && guard++ < 30);
        _toast = 'Hamle kalmadı, taşlar karıştırıldı';
        Sfx.instance.shuffle();
        Future<void>.delayed(const Duration(seconds: 2), () => mounted ? setState(() => _toast = null) : null);
        _kick();
      });
    }
    _kick();
  }

  void _undo() {
    if (_history.isEmpty) return;
    final (x1, y1, x2, y2, f) = _history.removeLast();
    g.restore(x1, y1, x2, y2, f);
    _sel = null;
    Sfx.instance.undo();
    _kick();
  }

  void _showHint() {
    _hint = g.findMove();
    Sfx.instance.hint();
    _kick();
  }

  @override
  Widget build(BuildContext context) {
    final sceneLevel = 1 + (widget.round * 13 + 40) % levelsPerTour;
    final scene = sceneFor(sceneLevel);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(
            child: p.simpleMode
                ? Backdrop(top: scene.top, bottom: scene.bottom, accent: scene.accent, pattern: scene.pattern, animate: !p.powerSave)
                : ChapterScenery.level(sceneLevel, placement: SceneryPlacement.table),
        ),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  const Text('Bağla', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                  Text('Tahta ${widget.round + 1} · en fazla iki dönüşlü yol',
                      style: TextStyle(color: Color(scene.accent), fontSize: 12, fontWeight: FontWeight.w800)),
                ]),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(color: Colors.white12, borderRadius: BorderRadius.circular(20)),
                child: Text('${g.remaining} taş', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
              ),
            ]),
            Expanded(
              child: LayoutBuilder(builder: (context, cons) {
                _size = cons.biggest;
                _fit();
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) => _tap(d.localPosition),
                  child: CustomPaint(size: cons.biggest, painter: _LinkPainter(this)),
                );
              }),
            ),
            if (_toast != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(_toast!, style: const TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w800)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                PressableButton(icon: Icons.undo_rounded, label: 'Geri al', size: 56, onTap: _history.isEmpty ? null : _undo),
                PressableButton(icon: Icons.lightbulb_rounded, label: 'İpucu', size: 56, onTap: _showHint),
                PressableButton(
                    icon: Icons.replay_rounded,
                    label: 'Yeni',
                    size: 56,
                    onTap: () => Navigator.of(context).pushReplacement(fadeRoute(LinkScreen(round: widget.round)))),
              ]),
            ),
          ]),
        ),
        if (_won)
          Positioned.fill(
            child: ModeResultCard(
              icon: Icons.hub_rounded,
              title: 'Hepsi bağlandı!',
              message: '+${15 * (Progress.festival ? 2 : 1)} yeşim · toplam ${p.linkWins} galibiyet',
              color: const Color(0xFF2B4C8C),
              actions: [
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pushReplacement(fadeRoute(LinkScreen(round: widget.round + 1))),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Sonraki tahta'),
                ),
              ],
            ),
          ),
      ]),
    );
  }
}

class _LinkPainter extends CustomPainter {
  final _LinkScreenState s;
  _LinkPainter(this.s);

  @override
  void paint(Canvas canvas, Size size) {
    final g = s.g;
    final dpr = WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
    final art = modeArt(s._pal, dpr * s._cw / kW);
    final pulse = 0.5 + 0.5 * math.sin(s._time * 5.5);
    final hint = s._hint;
    var k = 0;
    for (var y = 0; y < g.h; y++) {
      for (var x = 0; x < g.w; x++) {
        if (!g.filled(x, y)) continue;
        final appear = ((s._time - k * 0.01) / 0.3).clamp(0.0, 1.0);
        k++;
        if (appear <= 0) continue;
        final sel = s._sel == (x, y);
        final hinted = hint != null && (hint.$1 == (x, y) || hint.$2 == (x, y));
        var r = s._cell(x, y);
        if (sel) r = r.shift(const Offset(-2, -5));
        r = r.shift(Offset(0, -(1 - Curves.easeOutBack.transform(appear)) * 40));
        drawTileAt(canvas, art, g.faceAt(x, y), r,
            alpha: appear,
            glow: sel ? const Color(0xFFFFC94A) : (hinted ? const Color(0xFF9BF0D4) : null),
            glowK: sel ? 1 : pulse);
      }
    }
    // Kaybolan taşlar
    for (final o in s._gone) {
      final e = Curves.easeIn.transform(o.t);
      final r = s._cell(o.x, o.y);
      drawTileAt(canvas, art, o.face, Rect.fromCenter(center: r.center, width: r.width * (1 + 0.3 * e), height: r.height * (1 + 0.3 * e)),
          alpha: 1 - e, glow: const Color(0xFFFFE082), glowK: 1 - e);
    }
    // Bağlantı çizgileri: ışıklı, çizilerek uzayan
    for (final l in s._lines) {
      final pts = [for (final (x, y) in l.path) s._center(x, y)];
      final grow = (l.t / 0.35).clamp(0.0, 1.0);
      final fade = l.t < 0.6 ? 1.0 : 1 - (l.t - 0.6) / 0.4;
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      var total = 0.0;
      for (var i = 1; i < pts.length; i++) {
        total += (pts[i] - pts[i - 1]).distance;
      }
      var left = total * grow;
      for (var i = 1; i < pts.length && left > 0; i++) {
        final seg = (pts[i] - pts[i - 1]).distance;
        final q = seg <= left ? pts[i] : Offset.lerp(pts[i - 1], pts[i], left / seg)!;
        path.lineTo(q.dx, q.dy);
        left -= seg;
      }
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Color.fromRGBO(255, 217, 138, 0.35 * fade)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Color.fromRGBO(255, 248, 225, fade));
    }
    paintSparks(canvas, s._sparks);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
