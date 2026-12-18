import 'package:material_ui/material_ui.dart';

import '../core/board_code.dart';
import '../core/custom_layout.dart';
import 'editor_screen.dart';
import '../core/layout.dart';
import '../core/layout_gen.dart';
import '../core/layouts.dart';
import '../state/progress.dart';
import 'game_screen.dart';
import 'jade_style.dart';
import '../core/levels.dart';
import 'tile_art.dart';
import 'tile_preview.dart';
import 'widgets.dart';

class _Choice {
  final String name;
  final Layout Function() build;
  final String group;

  /// Benim grubundaysa kayıtlı dizilimin sırası.
  final int? custom;
  _Choice(this.name, this.group, this.build, {this.custom});
}

/// Oyuncunun çizdiği dizilimler ("Benim" grubu). Tahta kodu yalnız yerleşik
/// dizilimler içindir; bu yüzden sona eklenir ve kodda kullanılmaz.
List<_Choice> _customChoices() => [
      for (var i = 0; i < Progress.instance.customLayouts.length; i++)
        if (customLayoutFromJson(Progress.instance.customLayouts[i], i) case final l?)
          _Choice(l.name, 'Benim', () => l, custom: i),
    ];

const _shapeNames = {
  'kare': 'Kare', 'elmas': 'Elmas', 'oval': 'Oval', 'hac': 'Haç', 'kum_saati': 'Kum Saati',
  'kelebek': 'Kelebek', 'halka': 'Halka', 'kemer': 'Kemer', 'yurek': 'Yürek', 'agac': 'Ağaç',
  'kale': 'Kale', 'yildiz': 'Yıldız', 'lale': 'Lale', 'kubbe': 'Kubbe', 'hilal': 'Hilal',
  'balik': 'Balık', 'kus': 'Kuş', 'fener': 'Fener',
};

final Map<String, Layout> _layoutCache = {};

List<_Choice> _choices() {
  Layout gen(String shape, int size) {
    final key = '$shape-$size';
    return _layoutCache[key] ??= generateLayout('serbest_$key', _shapeNames[shape]!,
        GenParams(
          cols: [5, 6, 7][size],
          rows: [6, 7, 9][size],
          layers: [2, 3, 4][size],
          shape: shape,
          shrink: 0.2,
          offsetChance: [0.2, 0.4, 0.6][size],
          seed: shape.hashCode & 0xFFFF,
        ));
  }

  return [
    for (final s in _shapeNames.keys) _Choice(_shapeNames[s]!, 'Küçük', () => gen(s, 0)),
    for (final s in _shapeNames.keys) _Choice(_shapeNames[s]!, 'Orta', () => gen(s, 1)),
    for (final s in _shapeNames.keys) _Choice(_shapeNames[s]!, 'Büyük', () => gen(s, 2)),
    for (final l in allLayouts) _Choice(l.name, 'Klasik', () => l),
  ];
}

class FreePlayScreen extends StatefulWidget {
  const FreePlayScreen({super.key});

  @override
  State<FreePlayScreen> createState() => _FreePlayScreenState();
}

class _FreePlayScreenState extends State<FreePlayScreen> {
  final _base = _choices();
  late List<_Choice> _all = [..._base, ..._customChoices()];

  void _reloadCustom() => setState(() => _all = [..._base, ..._customChoices()]);

  Future<void> _openEditor([int? index]) async {
    await Navigator.of(context).push(fadeRoute(EditorScreen(index: index)));
    if (!mounted) return;
    _reloadCustom();
    if (_group == 'Benim' && _list.isEmpty) setState(() => _group = 'Küçük');
  }
  String _group = 'Küçük';
  int _sel = 0;
  int _difficulty = 1; // 0 kolay, 1 normal, 2 zor
  Progress get p => Progress.instance;

  List<_Choice> get _list => _all.where((c) => c.group == _group).toList();

  TableTheme get _theme => tableThemes.firstWhere((t) => t.id == p.theme, orElse: () => tableThemes.first);

  void _start({int? seed}) {
    final c = _list[_sel.clamp(0, _list.length - 1)];
    final layout = c.build();
    final groups = [10, 22, 36][_difficulty];
    final t = _theme;
    Navigator.of(context).push(fadeRoute(GameScreen(
      config: GameConfig(
        mode: GameMode.free,
        layout: layout,
        seed: seed ?? DateTime.now().microsecondsSinceEpoch & BoardCode.maxSeed,
        distinctGroups: groups,
        freeChoice: c.custom == null ? _all.indexOf(c) : null,
        freeDiff: _difficulty,
        title: c.name,
        subtitle: '${c.group} · ${['Kolay', 'Normal', 'Zor'][_difficulty]}',
        tableTop: t.top,
        tableThemeId: t.id,
        tableBottom: t.bottom,
        accent: t.accent,
        palette: TilePalette.byId(p.tileSet),
      ),
    )));
  }

  /// Bir arkadaşın paylaştığı tahta kodunu sorar ve aynı tahtayı açar.
  Future<void> _askCode() async {
    final ctl = TextEditingController();
    String? error;
    final code = await showDialog<BoardCode>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) {
          void submit() {
            final c = BoardCode.decode(ctl.text);
            if (c == null || c.choice >= _base.length) {
              setLocal(() => error = 'Bu kod geçerli değil');
            } else {
              Navigator.of(context).pop(c);
            }
          }

          return AlertDialog(
            backgroundColor: const Color(0xFF0E4A3B),
            title: const Text('Tahta kodu', style: TextStyle(color: Color(0xFFFFFBF0), fontWeight: FontWeight.w900)),
            content: TextField(
              controller: ctl,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(color: Color(0xFFFFD98A), fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 2),
              decoration: InputDecoration(
                hintText: 'XXXX-XXXX',
                hintStyle: const TextStyle(color: Colors.white30),
                errorText: error,
              ),
              onSubmitted: (_) => submit(),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Vazgeç', style: TextStyle(color: Colors.white70))),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE2A93B), foregroundColor: const Color(0xFF16233A)),
                onPressed: submit,
                child: const Text('Oyna', style: TextStyle(fontWeight: FontWeight.w900)),
              ),
            ],
          );
        },
      ),
    );
    ctl.dispose();
    if (code == null || !mounted) return;
    final choice = _all[code.choice];
    setState(() {
      _group = choice.group;
      _sel = _list.indexOf(choice);
      _difficulty = code.difficulty;
    });
    _start(seed: code.seed);
  }

  @override
  Widget build(BuildContext context) {
    final t = _theme;
    final chapter = tableThemes.indexOf(t);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(
          child: p.simpleMode
              ? Backdrop(top: t.top, bottom: t.bottom, accent: t.accent, animate: !p.powerSave)
              : ChapterScenery(
                  chapter: chapter,
                  stage: 0,
                  scene: SceneSpec(t.top, t.bottom, t.accent, chapter % scenePatterns),
                  placement: SceneryPlacement.map,
                ),
        ),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Expanded(
                child: Text('Serbest Oyun',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              ),
              // Dar ekranda yalnız simge (başlıkla çakışmasın).
              if (MediaQuery.sizeOf(context).width < 520) ...[
                IconButton(
                  tooltip: 'Dizilim çiz',
                  onPressed: () => _openEditor(),
                  icon: const Icon(Icons.edit_rounded, color: Color(0xFFFFD98A)),
                ),
                IconButton(
                  tooltip: 'Kodla oyna',
                  onPressed: _askCode,
                  icon: const Icon(Icons.tag_rounded, color: Color(0xFFFFD98A)),
                ),
              ] else ...[
                TextButton.icon(
                  onPressed: () => _openEditor(),
                  icon: const Icon(Icons.edit_rounded, color: Color(0xFFFFD98A), size: 18),
                  label: const Text('Dizilim çiz', style: TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w800)),
                ),
                TextButton.icon(
                  onPressed: _askCode,
                  icon: const Icon(Icons.tag_rounded, color: Color(0xFFFFD98A), size: 18),
                  label: const Text('Kodla oyna',
                      style: TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w800)),
                ),
              ],
              const SizedBox(width: 8),
            ]),
            Expanded(
              child: ContentWidth(max: 980, child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 16), children: [
                _label('Tahta boyu'),
                _segmented(['Küçük', 'Orta', 'Büyük', 'Klasik', if (_all.any((c) => c.custom != null)) 'Benim'], _group, (v) => setState(() {
                      _group = v;
                      _sel = 0;
                    })),
                const SizedBox(height: 12),
                _label('Dizilim'),
                LayoutBuilder(builder: (context, cons) {
                  final cols = (cons.maxWidth / 120).floor().clamp(3, 6);
                  return GridView.count(
                    crossAxisCount: cols,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.82,
                    children: [
                      for (var i = 0; i < _list.length; i++) _layoutCard(_list[i], i == _sel, () => setState(() => _sel = i)),
                    ],
                  );
                }),
                const SizedBox(height: 14),
                _label('Zorluk'),
                _segmented(['Kolay', 'Normal', 'Zor'], ['Kolay', 'Normal', 'Zor'][_difficulty],
                    (v) => setState(() => _difficulty = ['Kolay', 'Normal', 'Zor'].indexOf(v))),
                const SizedBox(height: 14),
                _label('Taş seti'),
                SizedBox(
                  height: 92,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final pal in TilePalette.all)
                      if (_setUnlocked(pal.id)) _setChip(pal),
                  ]),
                ),
                const SizedBox(height: 10),
                _label('Masa'),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final th in tableThemes)
                    if (th.unlockId == null || p.isUnlocked(th.unlockId!))
                      ChoiceChip(
                        label: Text(th.name),
                        selected: p.theme == th.id,
                        avatar: CircleAvatar(backgroundColor: Color(th.accent), radius: 8),
                        onSelected: (_) => setState(() => p.update((p) => p.theme = th.id)),
                      ),
                ]),
              ])),
            ),
            ContentWidth(max: 980, child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: BigButton(
                label: 'Başla',
                sublabel: '${_list[_sel.clamp(0, _list.length - 1)].name} · ${_list[_sel.clamp(0, _list.length - 1)].build().size} taş',
                icon: Icons.play_arrow_rounded,
                color: Color(t.accent),
                glow: true,
                onTap: _start,
              ),
            )),
          ]),
        ),
      ]),
    );
  }

  bool _setUnlocked(String id) => p.tileSetUnlocked(id);

  Widget _label(String s) => Padding(
        padding: const EdgeInsets.only(bottom: 6, left: 2),
        child: Text(s, style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w800, fontSize: 14)),
      );

  Widget _segmented(List<String> opts, String sel, ValueChanged<String> on) => Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          for (final o in opts)
            Expanded(
              child: GestureDetector(
                onTap: () => on(o),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: o == sel ? const Color(0xFFFFFBF0) : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(o,
                      style: TextStyle(
                          fontWeight: FontWeight.w800, color: o == sel ? const Color(0xFF0E4A3B) : Colors.white)),
                ),
              ),
            ),
        ]),
      );

  Widget _layoutCard(_Choice c, bool sel, VoidCallback onTap) {
    final l = c.build();
    return GestureDetector(
      onTap: onTap,
      // Kendi dizilimine basılı tut: editörde aç.
      onLongPress: c.custom == null ? null : () => _openEditor(c.custom),
      onSecondaryTap: c.custom == null ? null : () => _openEditor(c.custom),
      child: AnimatedScale(
        scale: sel ? 1.04 : 1,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: sel ? const Color(0xFFFFFBF0) : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: sel ? const Color(0xFFE2A93B) : Colors.white24, width: sel ? 2.5 : 1),
          ),
          child: Column(children: [
            Expanded(child: CustomPaint(painter: LayoutThumb(l, sel), size: Size.infinite)),
            const SizedBox(height: 4),
            Text(c.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w800, color: sel ? const Color(0xFF0E4A3B) : Colors.white)),
            Text('${l.size} taş',
                style: TextStyle(fontSize: 11, color: sel ? Colors.black54 : Colors.white60, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }

  Widget _setChip(TilePalette pal) {
    final sel = p.tileSet == pal.id;
    return GestureDetector(
      onTap: () => setState(() => p.update((p) {
            p.tileSet = pal.id;
            p.chapterTiles = false;
          })),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFFFFBF0) : Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: sel ? const Color(0xFFE2A93B) : Colors.white24, width: sel ? 2.5 : 1),
        ),
        child: Column(children: [
          Row(children: [
            TilePreview(face: 0, width: 26, palette: pal, shadow: false),
            const SizedBox(width: 3),
            TilePreview(face: 31, width: 26, palette: pal, shadow: false),
          ]),
          const SizedBox(height: 4),
          Text(pal.name,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: sel ? const Color(0xFF0E4A3B) : Colors.white)),
        ]),
      ),
    );
  }
}

/// Dizilimin küçük kuş bakışı önizlemesi; üst katmanlar daha açık.
class LayoutThumb extends CustomPainter {
  final Layout layout;
  final bool selected;
  LayoutThumb(this.layout, this.selected);

  @override
  void paint(Canvas canvas, Size size) {
    final (ew, eh) = layout.extent;
    var minX = 1 << 30, minY = 1 << 30, maxZ = 0;
    for (final s in layout.slots) {
      if (s.x < minX) minX = s.x;
      if (s.y < minY) minY = s.y;
      if (s.z > maxZ) maxZ = s.z;
    }
    final w = ew * 50.0, h = eh * 65.0;
    final sc = (size.width / w < size.height / h ? size.width / w : size.height / h) * 0.95;
    final ox = (size.width - w * sc) / 2, oy = (size.height - h * sc) / 2;
    final sorted = [...layout.slots]..sort((a, b) => a.z.compareTo(b.z));
    for (final s in sorted) {
      final r = Rect.fromLTWH(ox + (s.x - minX) * 50 * sc - s.z * 3, oy + (s.y - minY) * 65 * sc - s.z * 3, 96 * sc, 126 * sc);
      final t = maxZ == 0 ? 0.0 : s.z / maxZ;
      canvas.drawRRect(RRect.fromRectAndRadius(r.shift(const Offset(1.5, 1.5)), Radius.circular(12 * sc)),
          Paint()..color = const Color(0xFF1C7560));
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(12 * sc)),
          Paint()
            ..color = Color.lerp(selected ? const Color(0xFFE8DCC0) : const Color(0xFFCFC3A6),
                const Color(0xFFFFFCF3), t)!);
    }
  }

  @override
  bool shouldRepaint(LayoutThumb o) => o.layout != layout || o.selected != selected;
}
