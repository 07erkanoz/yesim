import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../audio/sfx.dart';
import '../core/layout.dart';
import '../core/layout_gen.dart';
import '../core/levels.dart';
import '../core/rng.dart';
import '../core/tray.dart';
import '../state/progress.dart';
import '../state/quests.dart';
import 'board_controller.dart' show kW, kH, kDx, kDy;
import 'mode_widgets.dart';
import 'tile_art.dart';
import 'widgets.dart';
import 'jade_style.dart';

/// 3'lü Tepsi modu.
class TrayScreen extends StatefulWidget {
  final int round;
  const TrayScreen({super.key, this.round = 0});

  @override
  State<TrayScreen> createState() => _TrayScreenState();
}

class _Fly {
  final int slot, face;
  final Rect from;
  double t = 0;
  _Fly(this.slot, this.face, this.from);
}

class _Clear {
  final int face;
  final Rect at;
  double t = 0;
  _Clear(this.face, this.at);
}

class _TrayScreenState extends State<TrayScreen> with SingleTickerProviderStateMixin {
  late TrayGame g;
  late final Ticker _ticker = createTicker(_tick);
  Duration _last = Duration.zero;
  double _time = 0;
  final _rnd = math.Random();
  final List<_Fly> _flies = [];
  final List<_Clear> _clears = [];
  final List<Spark2> _sparks = [];
  final Map<int, double> _trayX = {}; // tepsi taşlarının akıcı konumu
  int? _hint;
  bool _resultWin = false, _resultLose = false;
  Size _size = Size.zero;
  Progress get p => Progress.instance;
  late final TilePalette _pal = TilePalette.byId(p.tileSet);

  static const _boards = ['kalp', 'kubbe', 'kelebek', 'lale', 'mantar', 'kupa', 'ev', 'tac', 'kedi', 'fener2', 'zigurat', 'agac2'];

  /// İstatistik için oyun süresi.
  final Stopwatch _clock = Stopwatch();

  @override
  void initState() {
    super.initState();
    _newBoard();
    // Geliştirme: YESIM_DEMO=tray ipucuyla birkaç hamle oynar.
    if (Platform.environment['YESIM_DEMO'] == 'tray') {
      for (var k = 0; k < 5; k++) {
        Future<void>.delayed(Duration(milliseconds: 1800 + k * 450), () {
          final h = g.hint();
          if (h != null && mounted) _tap(_tileRect(h).center);
        });
      }
    }
  }

  void _newBoard() {
    final key = _boards[widget.round % _boards.length];
    final Layout l = pictogramLayout('tepsi_${widget.round}', pictogramNames[key] ?? 'Tepsi', pictograms[key]!,
        maxHeight: (2 + widget.round ~/ 3).clamp(2, 4));
    g = TrayGame.generate(l, DateTime.now().microsecondsSinceEpoch & 0x7FFFFFFF, distinct: (8 + widget.round).clamp(8, 20));
    _clock
      ..reset()
      ..start();
    p.recordStart('tray');
    _flies.clear();
    _clears.clear();
    _trayX.clear();
    _hint = null;
    _resultWin = _resultLose = false;
    _time = 0;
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
    for (final f in _flies) {
      f.t += dt / 0.3;
    }
    _flies.removeWhere((f) => f.t >= 1);
    for (final c in _clears) {
      c.t += dt / 0.4;
    }
    _clears.removeWhere((c) => c.t >= 1);
    tickSparks(_sparks, dt);
    setState(() {});
    final busy = _flies.isNotEmpty || _clears.isNotEmpty || _sparks.isNotEmpty || _time < 1.6 || _hint != null || _slidePending;
    if (!busy) _ticker.stop();
  }

  bool get _slidePending => _trayX.entries.any((e) => (e.value - _trayTargetX(g.tray.indexOf(e.key))).abs() > 0.5);

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // ---- Yerleşim ------------------------------------------------------------

  /// Tahta alanı ve tepsi alanı (aynı tuvalde).
  Rect get _boardArea => Rect.fromLTWH(0, 0, _size.width, _size.height * 0.78);
  double get _slotW => math.min(58, (_size.width - 40) / TrayGame.traySize);
  Rect get _trayRect {
    final w = _slotW * TrayGame.traySize + 24;
    return Rect.fromCenter(center: Offset(_size.width / 2, _size.height * 0.9), width: w, height: _slotW * 1.3 + 24);
  }

  double _trayTargetX(int i) => _trayRect.left + 12 + i * _slotW;
  Rect _traySlot(int i, {double? x}) => Rect.fromLTWH(x ?? _trayTargetX(i), _trayRect.top + 10, _slotW - 6, (_slotW - 6) * 1.3);

  /// Tahta taşlarının ekran dikdörtgenleri (katman kaydırmalı 2.5B).
  late double _sc;
  late Offset _org;
  void _fit() {
    var minX = double.infinity, minY = double.infinity, maxX = -double.infinity, maxY = -double.infinity;
    for (final s in g.layout.slots) {
      final x = s.x * kW / 2 - s.z * kDx, y = s.y * kH / 2 - s.z * kDy;
      minX = math.min(minX, x);
      minY = math.min(minY, y);
      maxX = math.max(maxX, x + kW + kDx);
      maxY = math.max(maxY, y + kH + kDy);
    }
    final a = _boardArea.deflate(12);
    _sc = math.min(a.width / (maxX - minX), a.height / (maxY - minY)).clamp(0.0, math.min(1.25, _size.shortestSide / 3.8 / kW));
    _org = Offset(a.center.dx - (minX + maxX) / 2 * _sc, a.center.dy - (minY + maxY) / 2 * _sc);
  }

  Rect _tileRect(int i) {
    final s = g.layout.slots[i];
    return Rect.fromLTWH(_org.dx + (s.x * kW / 2 - s.z * kDx) * _sc, _org.dy + (s.y * kH / 2 - s.z * kDy) * _sc, kW * _sc, kH * _sc);
  }

  List<int> get _drawOrder {
    final o = List.generate(g.faces.length, (i) => i);
    final sl = g.layout.slots;
    o.sort((a, b) {
      if (sl[a].z != sl[b].z) return sl[a].z.compareTo(sl[b].z);
      if (sl[a].y != sl[b].y) return sl[a].y.compareTo(sl[b].y);
      return sl[a].x.compareTo(sl[b].x);
    });
    return o;
  }

  // ---- Girdi ---------------------------------------------------------------

  void _tap(Offset pos) {
    if (_resultWin || _resultLose) return;
    for (final i in _drawOrder.reversed) {
      if (!g.present[i]) continue;
      if (!_tileRect(i).contains(pos)) continue;
      if (!g.isFree(i)) {
        Sfx.instance.blocked();
        HapticFeedback.lightImpact();
        return;
      }
      final from = _tileRect(i);
      final face = g.faces[i];
      final cleared = g.take(i);
      if (cleared == null) return;
      _hint = null;
      _flies.add(_Fly(i, face, from));
      Sfx.instance.select();
      HapticFeedback.selectionClick();
      if (cleared.isNotEmpty) {
        Future<void>.delayed(const Duration(milliseconds: 300), () {
          if (!mounted) return;
          for (final t in cleared) {
            final x = _trayX[t] ?? _trayTargetX(0);
            final r = _traySlot(0, x: x);
            _clears.add(_Clear(g.faces[t], r));
            burst(_sparks, r.center, _rnd, n: 14);
            _trayX.remove(t);
          }
          Sfx.instance.match(3);
          HapticFeedback.mediumImpact();
          questBump('matches');
          _checkEnd();
          _kick();
        });
      } else {
        Future<void>.delayed(const Duration(milliseconds: 320), _checkEnd);
      }
      _kick();
      return;
    }
  }

  void _checkEnd() {
    if (!mounted) return;
    if (g.won && !_resultWin) {
      _resultWin = true;
      p.update((p) {
        p.trayWins++;
        p.recordWin('tray', _clock.elapsedMilliseconds / 1000);
        p.jade += 15 * (Progress.festival ? 2 : 1);
      });
      questBump('wins');
      Sfx.instance.win();
    } else if (g.lost && !_resultLose) {
      _resultLose = true;
      Sfx.instance.blocked();
    }
    setState(() {});
  }

  void _undo() {
    final i = g.undo();
    if (i == null) return;
    _trayX.remove(i);
    _resultLose = false;
    Sfx.instance.undo();
    _kick();
  }

  void _showHint() {
    _hint = g.hint();
    Sfx.instance.hint();
    _kick();
  }

  void _shuffle() {
    g.shuffle(Rng(DateTime.now().millisecondsSinceEpoch));
    Sfx.instance.shuffle();
    _kick();
  }

  @override
  Widget build(BuildContext context) {
    final sceneLevel = 1 + widget.round * 9 % levelsPerTour;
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
                  const Text("3'lü Tepsi", style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                  Text('Tahta ${widget.round + 1} · ${g.layout.name}',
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
                  child: CustomPaint(size: cons.biggest, painter: _TrayPainter(this)),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                PressableButton(icon: Icons.undo_rounded, label: 'Geri al', size: 56, onTap: g.canUndo ? _undo : null),
                PressableButton(icon: Icons.lightbulb_rounded, label: 'İpucu', size: 56, onTap: _showHint),
                PressableButton(icon: Icons.shuffle_rounded, label: 'Karıştır', size: 56, onTap: _shuffle),
                PressableButton(icon: Icons.replay_rounded, label: 'Baştan', size: 56, onTap: () => setState(_newBoard)),
              ]),
            ),
          ]),
        ),
        if (_resultWin)
          Positioned.fill(
            child: ModeResultCard(
              icon: Icons.emoji_events_rounded,
              title: 'Tepsi temizlendi!',
              message: '+${15 * (Progress.festival ? 2 : 1)} yeşim · toplam ${p.trayWins} galibiyet',
              color: const Color(0xFFB8862E),
              actions: [
                FilledButton.icon(
                  onPressed: () => Navigator.of(context).pushReplacement(fadeRoute(TrayScreen(round: widget.round + 1))),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('Sonraki tahta'),
                ),
              ],
            ),
          ),
        if (_resultLose)
          Positioned.fill(
            child: ModeResultCard(
              icon: Icons.inventory_2_rounded,
              title: 'Tepsi doldu',
              message: 'Son hamleleri geri alıp başka bir yol deneyebilirsin.',
              color: const Color(0xFFB3362C),
              actions: [
                FilledButton.icon(onPressed: _undo, icon: const Icon(Icons.undo_rounded), label: const Text('Geri al')),
                OutlinedButton.icon(
                    onPressed: () => setState(_newBoard), icon: const Icon(Icons.replay_rounded), label: const Text('Baştan')),
              ],
            ),
          ),
      ]),
    );
  }
}

class _TrayPainter extends CustomPainter {
  final _TrayScreenState s;
  _TrayPainter(this.s);

  @override
  void paint(Canvas canvas, Size size) {
    final g = s.g;
    final dpr = WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;
    final art = modeArt(s._pal, dpr * math.max(s._sc, s._slotW / kW));
    final pulse = 0.5 + 0.5 * math.sin(s._time * 5.5);
    // Tahta
    var k = 0;
    for (final i in s._drawOrder) {
      if (!g.present[i]) continue;
      final appear = ((s._time - k * 0.008 - g.layout.slots[i].z * 0.12) / 0.35).clamp(0.0, 1.0);
      k++;
      if (appear <= 0) continue;
      var r = s._tileRect(i);
      r = r.shift(Offset(0, -(1 - Curves.easeOutBack.transform(appear)) * 60));
      drawTileAt(canvas, art, g.faces[i], r,
          alpha: appear, dim: g.isFree(i) ? 0 : 0.38, glow: s._hint == i ? const Color(0xFF9BF0D4) : null, glowK: pulse);
    }
    // Tepsi kutusu
    final tr = s._trayRect;
    canvas.drawRRect(RRect.fromRectAndRadius(tr, const Radius.circular(20)), Paint()..color = const Color(0xE60C2E28));
    canvas.drawRRect(RRect.fromRectAndRadius(tr, const Radius.circular(20)), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = g.tray.length >= TrayGame.traySize - 1 ? const Color(0xFFB3362C) : const Color(0x88E2A93B));
    for (var i = 0; i < TrayGame.traySize; i++) {
      canvas.drawRRect(RRect.fromRectAndRadius(s._traySlot(i), const Radius.circular(8)), Paint()..color = const Color(0x22FFFFFF));
    }
    // Tepsideki taşlar (uçanlar hariç), yeni konumlarına kayarak
    final flying = {for (final f in s._flies) f.slot};
    for (var i = 0; i < g.tray.length; i++) {
      final t = g.tray[i];
      if (flying.contains(t)) continue;
      final target = s._trayTargetX(i);
      final cur = s._trayX[t] ?? target;
      final nx = cur + (target - cur) * 0.25;
      s._trayX[t] = nx;
      drawTileAt(canvas, art, g.faces[t], s._traySlot(i, x: nx));
    }
    // Uçan taşlar
    for (final f in s._flies) {
      final idx = g.tray.indexOf(f.slot);
      final to = s._traySlot(idx < 0 ? 0 : idx);
      final e = Curves.easeInOutCubic.transform(f.t.clamp(0.0, 1.0));
      final r = Rect.lerp(f.from, to, e)!.shift(Offset(0, -math.sin(e * math.pi) * 40));
      drawTileAt(canvas, art, f.face, r);
      if (f.t >= 0.98 && idx >= 0) s._trayX[f.slot] = to.left;
    }
    // Patlayan üçlüler
    for (final c in s._clears) {
      final e = Curves.easeOut.transform(c.t);
      final r = Rect.fromCenter(center: c.at.center, width: c.at.width * (1 + 0.4 * e), height: c.at.height * (1 + 0.4 * e));
      drawTileAt(canvas, art, c.face, r, alpha: 1 - e, glow: const Color(0xFFFFD98A), glowK: 1 - e);
    }
    paintSparks(canvas, s._sparks);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => true;
}
