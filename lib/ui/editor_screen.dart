import 'package:material_ui/material_ui.dart';

import '../core/custom_layout.dart';
import '../core/layout.dart';
import '../state/progress.dart';
import 'game_screen.dart';
import 'tile_art.dart';
import 'widgets.dart';

/// Dizilim Atölyesi: oyuncu katman katman kendi tahtasını çizer, kaydeder, oynar.
class EditorScreen extends StatefulWidget {
  /// Düzenlenecek kayıtlı dizilimin sırası (yoksa yeni dizilim).
  final int? index;
  const EditorScreen({super.key, this.index});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  final _g = EditorGrid();
  int _layer = 0;
  int? _index;
  String _name = '';
  String? _toast;

  /// Sürüklerken: true = ekle, false = kaldır (ilk hücreye göre).
  bool? _dragAdd;
  (int, int)? _lastCell;

  Progress get p => Progress.instance;

  @override
  void initState() {
    super.initState();
    _index = widget.index;
    final i = _index;
    if (i != null && i < p.customLayouts.length) {
      final l = customLayoutFromJson(p.customLayouts[i], i);
      if (l != null) {
        _g.load(l);
        _name = l.name;
      }
    }
  }

  void _say(String s) {
    setState(() => _toast = s);
    Future<void>.delayed(const Duration(milliseconds: 2200), () {
      if (mounted && _toast == s) setState(() => _toast = null);
    });
  }

  (int, int)? _cellAt(Offset pos, Size size) {
    final m = _metrics(size);
    final x = ((pos.dx - m.$1) / m.$3).floor();
    final y = ((pos.dy - m.$2) / m.$4).floor();
    if (x < 0 || y < 0 || x >= _g.cols || y >= _g.rows) return null;
    return (x, y);
  }

  /// (sol, üst, hücre genişliği, hücre yüksekliği): taş oranı 50:65.
  (double, double, double, double) _metrics(Size size) {
    final cw = (size.width / _g.cols).clamp(0.0, size.height / _g.rows * 50 / 65);
    final ch = cw * 65 / 50;
    return ((size.width - cw * _g.cols) / 2, (size.height - ch * _g.rows) / 2, cw, ch);
  }

  void _tapCell((int, int)? c) {
    if (c == null) return;
    final ok = _g.toggle(c.$1, c.$2, _layer);
    if (!ok && _layer > 0 && !_g.has(c.$1, c.$2, _layer)) _say('Bu kata koymak için altında taş olmalı');
    if (!ok && _g.count >= EditorGrid.maxTiles) _say('En fazla ${EditorGrid.maxTiles} taş');
    setState(() {});
  }

  void _dragCell((int, int)? c) {
    if (c == null || c == _lastCell) return;
    _lastCell = c;
    final has = _g.has(c.$1, c.$2, _layer);
    _dragAdd ??= !has;
    if (_dragAdd! != has) {
      _g.toggle(c.$1, c.$2, _layer);
      setState(() {});
    }
  }

  Future<Layout?> _validLayout() async {
    final pr = _g.problem();
    if (pr != null) {
      _say(pr);
      return null;
    }
    final l = _g.toLayout('ozel_${_index ?? p.customLayouts.length}', _name.isEmpty ? 'Dizilimim' : _name);
    if (!EditorGrid.dealable(l)) {
      _say('Bu dizilim çözülebilir dağıtılamıyor; taşları biraz aç');
      return null;
    }
    return l;
  }

  Future<void> _save() async {
    if (await _validLayout() == null) return;
    if (!mounted) return;
    final ctl = TextEditingController(text: _name.isEmpty ? 'Dizilimim ${p.customLayouts.length + 1}' : _name);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0E4A3B),
        title: const Text('Dizilimin adı', style: TextStyle(color: Color(0xFFFFFBF0), fontWeight: FontWeight.w900)),
        content: TextField(
          controller: ctl,
          autofocus: true,
          maxLength: 24,
          style: const TextStyle(color: Color(0xFFFFFBF0), fontSize: 18, fontWeight: FontWeight.w800),
          onSubmitted: (v) => Navigator.of(context).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Vazgeç', style: TextStyle(color: Colors.white70))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE2A93B), foregroundColor: const Color(0xFF16233A)),
            onPressed: () => Navigator.of(context).pop(ctl.text),
            child: const Text('Kaydet', style: TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (name == null || name.trim().isEmpty) return;
    _name = name.trim();
    final l = _g.toLayout('ozel', _name);
    p.update((p) {
      final j = customLayoutToJson(l);
      if (_index != null && _index! < p.customLayouts.length) {
        p.customLayouts[_index!] = j;
      } else {
        p.customLayouts.add(j);
        _index = p.customLayouts.length - 1;
      }
    });
    _say('Kaydedildi: Serbest Oyun › Benim');
  }

  Future<void> _play() async {
    final l = await _validLayout();
    if (l == null || !mounted) return;
    final t = tableThemes.firstWhere((t) => t.id == p.theme, orElse: () => tableThemes.first);
    Navigator.of(context).push(fadeRoute(GameScreen(
      config: GameConfig(
        mode: GameMode.free,
        layout: l,
        seed: DateTime.now().microsecondsSinceEpoch & 0x1FFFFFF,
        distinctGroups: 22,
        title: l.name,
        subtitle: 'Benim dizilimim',
        tableTop: t.top,
        tableThemeId: t.id,
        tableBottom: t.bottom,
        accent: t.accent,
        palette: TilePalette.byId(p.tileSet),
      ),
    )));
  }

  void _delete() {
    final i = _index;
    if (i == null) return;
    p.update((p) => p.customLayouts.removeAt(i));
    Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final problem = _g.problem();
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: false)),
        SafeArea(
          child: ContentWidth(
            max: 900,
            child: Column(children: [
              Row(children: [
                IconButton(
                    onPressed: () => Navigator.maybePop(context),
                    icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
                const Expanded(
                  child: Text('Dizilim Atölyesi',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                ),
                if (_index != null)
                  IconButton(
                    tooltip: 'Sil',
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.white70),
                  ),
                Container(
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: const Color(0xFF16233A), borderRadius: BorderRadius.circular(20)),
                  child: Text('${_g.count} taş',
                      style: TextStyle(
                          color: problem == null ? const Color(0xFF9BF0D4) : const Color(0xFFFFD98A),
                          fontWeight: FontWeight.w900)),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(children: [
                  const Text('Kat', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 10),
                  for (var z = 0; z < _g.layers; z++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text('${z + 1}'),
                        selected: _layer == z,
                        selectedColor: const Color(0xFFE2A93B),
                        onSelected: (_) => setState(() => _layer = z),
                      ),
                    ),
                ]),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: LayoutBuilder(builder: (context, cons) {
                    final size = cons.biggest;
                    return MouseRegion(
                      cursor: SystemMouseCursors.precise,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (d) => _tapCell(_cellAt(d.localPosition, size)),
                        onPanStart: (d) {
                          _dragAdd = null;
                          _lastCell = null;
                          _dragCell(_cellAt(d.localPosition, size));
                        },
                        onPanUpdate: (d) => _dragCell(_cellAt(d.localPosition, size)),
                        onPanEnd: (_) => _dragAdd = null,
                        child: CustomPaint(size: size, painter: _EditorPainter(_g, _layer, _metrics(size))),
                      ),
                    );
                  }),
                ),
              ),
              AnimatedOpacity(
                opacity: (_toast ?? problem) != null ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: Text(_toast ?? problem ?? '',
                    style: const TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w800)),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: Row(children: [
                  IconButton.outlined(
                    tooltip: 'Temizle',
                    onPressed: () => setState(_g.clear),
                    style: IconButton.styleFrom(
                        foregroundColor: Colors.white70, side: const BorderSide(color: Colors.white24)),
                    icon: const Icon(Icons.layers_clear_rounded),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _save,
                      style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1F7A63)),
                      icon: const Icon(Icons.save_rounded),
                      label: const Text('Kaydet', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _play,
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFE2A93B), foregroundColor: const Color(0xFF16233A)),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Dene', style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _EditorPainter extends CustomPainter {
  final EditorGrid g;
  final int layer;
  final (double, double, double, double) m;
  _EditorPainter(this.g, this.layer, this.m);

  @override
  void paint(Canvas canvas, Size size) {
    final (ox, oy, cw, ch) = m;
    final grid = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x22FFFFFF);
    final canPlace = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..color = const Color(0x66FFD98A);
    for (var x = 0; x < g.cols; x++) {
      for (var y = 0; y < g.rows; y++) {
        final r = Rect.fromLTWH(ox + x * cw, oy + y * ch, cw, ch).deflate(2);
        final rr = RRect.fromRectAndRadius(r, Radius.circular(cw * 0.12));
        final placeable = !g.has(x, y, layer) && (layer == 0 || g.has(x, y, layer - 1));
        canvas.drawRRect(rr, layer > 0 && placeable ? canPlace : grid);
      }
    }
    final tiles = g.cells.toList()..sort((a, b) => a.$3.compareTo(b.$3));
    final lift = cw * 0.07;
    for (final (x, y, z) in tiles) {
      final r = Rect.fromLTWH(ox + x * cw - z * lift, oy + y * ch - z * lift, cw, ch).deflate(3);
      final rr = RRect.fromRectAndRadius(r, Radius.circular(cw * 0.14));
      final active = z == layer;
      final above = z > layer;
      canvas.drawRRect(rr.shift(Offset(lift * 0.6, lift * 0.8)), Paint()..color = const Color(0xFF1C7560));
      canvas.drawRRect(
        rr,
        Paint()
          ..color = active
              ? const Color(0xFFFFFBF0)
              : above
                  ? const Color(0x88FFFBF0)
                  : Color.lerp(const Color(0xFFB9AE93), const Color(0xFFE8DCC0), z / 3)!,
      );
      if (active) {
        canvas.drawRRect(
          rr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = const Color(0xFFE2A93B),
        );
      }
      final tp = TextPainter(
        text: TextSpan(
            text: '${z + 1}',
            style: TextStyle(
                color: active ? const Color(0xFF16233A) : const Color(0x9916233A),
                fontSize: cw * 0.32,
                fontWeight: FontWeight.w900)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, r.center - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _EditorPainter old) => true;
}
