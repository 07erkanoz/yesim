import 'package:material_ui/material_ui.dart';

import '../core/levels.dart';
import '../state/progress.dart';
import 'tile_art.dart';
import 'jade_style.dart';
import 'tile_preview.dart';
import 'widgets.dart';

/// Taş setleri ve masa temaları; kilitliler hangi bölümde açılacağını gösterir.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  Progress get p => Progress.instance;

  bool _setUnlocked(String id) => p.tileSetUnlocked(id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Text('Koleksiyon', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              const Spacer(),
              JadeCounter(value: p.jade),
              const SizedBox(width: 12),
            ]),
            Expanded(
              child: ContentWidth(child: ListView(padding: const EdgeInsets.all(16), children: [
                const Text('Taş setleri', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                PopIn(child: _autoCard()),
                for (var i = 0; i < TilePalette.all.length; i++)
                  PopIn(delay: Duration(milliseconds: 60 * i), child: _setCard(TilePalette.all[i])),
                const SizedBox(height: 16),
                const Text('Masalar', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                for (final t in tableThemes) _themeCard(t),
              ])),
            ),
          ]),
        ),
      ]),
    );
  }

  /// Otomatik mod: macerada her durağın kendi taş modeli.
  Widget _autoCard() {
    final sel = p.chapterTiles;
    final cur = TilePalette.byId(chapterTileSet(p.currentLevel));
    return GestureDetector(
      onTap: () => setState(() => p.update((p) => p.chapterTiles = true)),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFFFFBF0) : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: sel ? const Color(0xFFE2A93B) : Colors.white24, width: sel ? 2.5 : 1),
        ),
        child: Row(children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: const Color(0xFF1F7A63), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.auto_awesome_motion_rounded, color: Colors.white, size: 30),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Durak Taşları (otomatik)',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: sel ? const Color(0xFF0E4A3B) : Colors.white)),
              Text('Macerada taşlar her durakta değişir. Şu an: ${cur.name}',
                  style: TextStyle(fontSize: 13, color: sel ? Colors.black54 : Colors.white60, fontWeight: FontWeight.w600)),
            ]),
          ),
          Icon(sel ? Icons.check_circle_rounded : Icons.circle_outlined, color: sel ? const Color(0xFF1C7560) : Colors.white54),
        ]),
      ),
    );
  }

  Widget _setCard(TilePalette pal) {
    final unlocked = _setUnlocked(pal.id);
    final sel = !p.chapterTiles && p.tileSet == pal.id;
    return GestureDetector(
      onTap: unlocked
          ? () => setState(() => p.update((p) {
                p.tileSet = pal.id;
                p.chapterTiles = false; // seçilen set macerada da geçerli
              }))
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFFFFFBF0) : Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: sel ? const Color(0xFFE2A93B) : Colors.white24, width: sel ? 2.5 : 1),
        ),
        child: Row(children: [
          Opacity(
            opacity: unlocked ? 1 : 0.45,
            child: Row(children: [
              for (final f in const [0, 13, 31, 36])
                Padding(padding: const EdgeInsets.only(right: 4), child: TilePreview(face: f, width: 38, palette: pal)),
            ]),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(pal.name,
                  style: TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w900, color: sel ? const Color(0xFF0E4A3B) : Colors.white)),
              Text(
                  unlocked
                      ? (sel ? 'Kullanılıyor' : 'Seçmek için dokun')
                      : '${p.tileSetUnlockLevel(pal.id)}. bölümde açılır',
                  style: TextStyle(fontSize: 13, color: sel ? Colors.black54 : Colors.white60, fontWeight: FontWeight.w600)),
            ]),
          ),
          Icon(unlocked ? (sel ? Icons.check_circle_rounded : Icons.circle_outlined) : Icons.lock_rounded,
              color: sel ? const Color(0xFF1C7560) : Colors.white54),
        ]),
      ),
    );
  }

  Widget _themeCard(TableTheme t) {
    final unlocked = t.unlockId == null || p.isUnlocked(t.unlockId!);
    final sel = p.theme == t.id;
    final u = t.unlockId == null ? null : p.unlockFor(t.unlockId!);
    return GestureDetector(
      onTap: unlocked ? () => setState(() => p.update((p) => p.theme = t.id)) : null,
      child: Container(
        height: 74,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Color(t.top),
          border: Border.all(color: sel ? const Color(0xFFE2A93B) : Colors.white24, width: sel ? 2.5 : 1),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              ChapterScenery.artwork(tableThemes.indexOf(t)),
              width: 50,
              height: 42,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(unlocked ? t.name : '${t.name} · ${u?.level}. bölümde',
                style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
          ),
          Icon(unlocked ? (sel ? Icons.check_circle_rounded : Icons.circle_outlined) : Icons.lock_rounded,
              color: Colors.white70),
        ]),
      ),
    );
  }
}
