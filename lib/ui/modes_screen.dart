import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../state/progress.dart';
import 'free_play_screen.dart';
import 'game_screen.dart';
import 'link_screen.dart';
import 'tile_art.dart';
import 'tile_preview.dart';
import 'tray_screen.dart';
import 'widgets.dart';

/// Oyun modları: Zen, 3'lü Tepsi, Bağla, Serbest Oyun.
class ModesScreen extends StatefulWidget {
  const ModesScreen({super.key});

  @override
  State<ModesScreen> createState() => _ModesScreenState();
}

class _ModesScreenState extends State<ModesScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  Progress get p => Progress.instance;

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  Future<void> _go(Widget w) async {
    await Navigator.of(context).push(fadeRoute(w));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pal = TilePalette.byId(p.tileSet);
    final zenSave = p.savedGame('zen');
    final memSave = p.savedGame('memory');
    final memRound = p.modeStats['memory']?.won ?? 0;
    final cards = [
      _ModeCard(
        title: 'Zen',
        text: 'Süre yok, puan yok. Tahta bitince yenisi gelir; müzik eşliğinde rahatla.',
        stat: '${p.zenBoards} tahta',
        icon: Icons.spa_rounded,
        color: const Color(0xFF1F7A63),
        faces: const [38, 13, 31],
        palette: pal,
        anim: _a,
        onTap: () => _go(GameScreen(config: zenSave != null ? GameConfig.fromSave(zenSave) : GameConfig.zen(p.zenBoards))),
      ),
      _ModeCard(
        title: 'Hafıza',
        text: 'Taşlar yüzü kapalı. Açık bir taşı çevir, eşini hatırla; yanlışsa ikisi de geri kapanır.',
        stat: '$memRound tahta',
        icon: Icons.psychology_rounded,
        color: const Color(0xFF2B4C8C),
        faces: const [21, 21, 30],
        palette: pal,
        anim: _a,
        onTap: () => _go(GameScreen(config: memSave != null ? GameConfig.fromSave(memSave) : GameConfig.memory(memRound))),
      ),
      _ModeCard(
        title: "3'lü Tepsi",
        text: 'Üstü açık taşlara dokun, tepsiye insin. Aynı üçü yan yana gelince patlar. Tepsi dolmasın!',
        stat: '${p.trayWins} galibiyet',
        icon: Icons.view_week_rounded,
        color: const Color(0xFFB8862E),
        faces: const [4, 4, 4],
        palette: pal,
        anim: _a,
        onTap: () => _go(TrayScreen(round: p.trayWins)),
      ),
      _ModeCard(
        title: 'Bağla',
        text: 'Aynı iki taşı, en fazla iki dönüş yapan bir çizgiyle birleştir.',
        stat: '${p.linkWins} galibiyet',
        icon: Icons.hub_rounded,
        color: const Color(0xFF2B4C8C),
        faces: const [27, 20, 27],
        palette: pal,
        anim: _a,
        onTap: () => _go(LinkScreen(round: p.linkWins)),
      ),
      _ModeCard(
        title: 'Serbest Oyun',
        text: 'Klasik Mahjong: tahtayı, taş setini ve zorluğu sen seç.',
        stat: '',
        icon: Icons.dashboard_customize_rounded,
        color: const Color(0xFF7A4A6E),
        faces: const [0, 9, 18],
        palette: pal,
        anim: _a,
        onTap: () => _go(const FreePlayScreen()),
      ),
    ];
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Text('Oyun Modları', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
            ]),
            Expanded(
              child: LayoutBuilder(builder: (context, cons) {
                final cols = cons.maxWidth > 760 ? 2 : 1;
                // Kart yüksekliği sabit: geniş pencerede kartlar boş alana gerilmez.
                return ContentWidth(
                  max: 1080,
                  child: GridView(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                      mainAxisExtent: 156,
                    ),
                    children: [for (var i = 0; i < cards.length; i++) PopIn(delay: Duration(milliseconds: 80 * i), child: cards[i])],
                  ),
                );
              }),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _ModeCard extends StatelessWidget {
  final String title, text, stat;
  final IconData icon;
  final Color color;
  final List<int> faces;
  final TilePalette palette;
  final Animation<double> anim;
  final VoidCallback onTap;
  const _ModeCard({
    required this.title,
    required this.text,
    required this.stat,
    required this.icon,
    required this.color,
    required this.faces,
    required this.palette,
    required this.anim,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xE60C2E28),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x66FFD98A)),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 14, offset: Offset(0, 6))],
        ),
        child: Row(children: [
          // Süzülen üç taş
          SizedBox(
            width: 110,
            child: AnimatedBuilder(
              animation: anim,
              builder: (_, _) => Stack(alignment: Alignment.center, children: [
                for (var i = 0; i < 3; i++)
                  Transform.translate(
                    offset: Offset((i - 1) * 26.0, math.sin(anim.value * math.pi * 2 + i * 1.3) * 5),
                    child: Transform.rotate(
                      angle: (i - 1) * 0.18,
                      child: TilePreview(face: faces[i], width: 42, palette: palette),
                    ),
                  ),
              ]),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                  child: Icon(icon, color: Colors.white, size: 18),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                ),
              ]),
              const SizedBox(height: 6),
              Text(text, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              if (stat.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(stat, style: const TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w800, fontSize: 12)),
              ],
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.white70),
        ]),
      ),
      ),
    );
  }
}
