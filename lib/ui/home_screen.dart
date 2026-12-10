import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/levels.dart';
import '../state/progress.dart';
import '../update/update_sheet.dart';
import '../update/updater.dart';
import 'about_screen.dart';
import 'achievements_screen.dart';
import 'album_screen.dart';
import '../state/quests.dart';
import 'collection_screen.dart';
import 'daily_screen.dart';
import 'game_screen.dart';
import 'mascot.dart';
import 'modes_screen.dart';
import 'journey_screen.dart';
import 'settings_screen.dart';
import 'talents_screen.dart';
import 'wheel_screen.dart';
import 'tile_art.dart';
import 'tile_preview.dart';
import 'widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _float =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  Progress get p => Progress.instance;

  @override
  void initState() {
    super.initState();
    p.addListener(_changed);
    // Android: günde bir kez sessizce yeni sürüm denetle; varsa şık kartla sor.
    Future<void>.delayed(const Duration(seconds: 3), _autoUpdateCheck);
  }

  Future<void> _autoUpdateCheck() async {
    if (!Updater.supported || !p.autoUpdate || !mounted) return;
    final now = DateTime.now();
    final today = '${now.year}-${now.month}-${now.day}';
    if (p.lastUpdateCheck == today) return;
    try {
      final info = await Updater.check();
      p.update((p) => p.lastUpdateCheck = today);
      if (info == null || !mounted) return;
      // "Sonra" denen sürüm 3 gün sorulmaz
      final parts = p.updateSnooze.split('|');
      if (parts.length == 2 && parts[0] == info.version) {
        final since = DateTime.tryParse(parts[1]);
        if (since != null && now.difference(since).inDays < 3) return;
      }
      p.update((p) => p.updateSnooze = '${info.version}|${now.toIso8601String()}');
      await showUpdateSheet(context, info, await Updater.currentVersion());
    } catch (_) {
      // Çevrimdışıyken sessiz kal; oyun internetsiz çalışır.
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    p.removeListener(_changed);
    _float.dispose();
    super.dispose();
  }

  Future<void> _go(Widget w) async {
    await Navigator.of(context).push(fadeRoute(w));
    if (mounted) setState(() {});
  }

  String _todayKey() {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final ch = chapterOf(p.currentLevel);
    final palette = TilePalette.byId(p.tileSet);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: LayoutBuilder(builder: (context, cons) {
            if (p.simpleMode) return _simple(ch, palette, cons);
            final wide = cons.maxWidth > 760;
            final menu = _menu(ch);
            final hero = _hero(palette, cons.maxWidth);
            return Column(children: [
              _topRow(),
              Expanded(
                child: wide
                    ? Row(children: [
                        Expanded(child: hero),
                        SizedBox(width: math.min(440, cons.maxWidth * 0.45), child: Center(child: SingleChildScrollView(child: menu))),
                        const SizedBox(width: 32),
                      ])
                    : SingleChildScrollView(
                        child: Column(children: [
                          SizedBox(height: math.min(300, cons.maxHeight * 0.4), child: hero),
                          menu,
                        ]),
                      ),
              ),
            ]);
          }),
        ),
      ]),
    );
  }

  /// Sade Mod: dev başlık, iki dev düğme, başka hiçbir şey.
  Widget _simple(Chapter ch, TilePalette palette, BoxConstraints cons) {
    Widget big(String label, String sub, IconData icon, Color col, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              height: 110,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              decoration: BoxDecoration(
                color: col,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white54, width: 2),
                boxShadow: [BoxShadow(color: Color.lerp(col, Colors.black, 0.4)!, offset: const Offset(0, 6))],
              ),
              child: Row(children: [
                Icon(icon, color: Colors.white, size: 54),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(label,
                          maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900)),
                    ),
                    Text(sub,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ]),
            ),
          ),
        );
    return Column(children: [
      Align(
        alignment: Alignment.topRight,
        child: IconButton(
          iconSize: 34,
          onPressed: () => _go(const SettingsScreen()),
          icon: const Icon(Icons.settings_rounded, color: Colors.white),
        ),
      ),
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(children: [
                SizedBox(height: math.min(260, cons.maxHeight * 0.32), child: _hero(palette, cons.maxWidth)),
                const SizedBox(height: 16),
                big('Oyna', 'Bölüm ${p.currentLevel}', Icons.play_arrow_rounded, Color(ch.color),
                    () => _go(GameScreen(config: GameConfig.level(p.currentLevel)))),
                if (p.isUnlocked('daily'))
                  big('Günün Bulmacası', 'Her gün yeni tahta', Icons.calendar_month_rounded, const Color(0xFFA35CB8),
                      () => _go(const DailyScreen())),
              ]),
            ),
          ),
        ),
      ),
    ]);
  }

  /// Günlük görevler: üç görev, ilerleme çubukları, bitenler altın tik.
  Widget _questsCard() {
    final qs = questsToday();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: const Color(0xE60C2E28),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x55FFD98A)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.task_alt_rounded, color: Color(0xFFFFD98A), size: 22),
          const SizedBox(width: 8),
          const Text('Günlük Görevler', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900)),
          const Spacer(),
          Icon(p.questBonus ? Icons.redeem_rounded : Icons.card_giftcard_rounded,
              color: p.questBonus ? Colors.white38 : const Color(0xFFFFD98A), size: 22),
        ]),
        const SizedBox(height: 8),
        for (final q in qs)
          Builder(builder: (_) {
            final v = questValue(q);
            final done = v >= q.target;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Icon(done ? Icons.check_circle_rounded : q.kind.icon,
                    color: done ? const Color(0xFFE2A93B) : Colors.white70, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(q.text,
                        style: TextStyle(
                            color: done ? Colors.white54 : Colors.white,
                            fontWeight: FontWeight.w700,
                            decoration: done ? TextDecoration.lineThrough : null)),
                    const SizedBox(height: 3),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: v / q.target),
                        duration: const Duration(milliseconds: 700),
                        builder: (_, t, _) => LinearProgressIndicator(
                          value: t,
                          minHeight: 6,
                          backgroundColor: Colors.white12,
                          color: done ? const Color(0xFFE2A93B) : const Color(0xFF9BF0D4),
                        ),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(width: 10),
                const JadeGem(size: 16),
                Text(' ${q.reward}', style: const TextStyle(color: Color(0xFF9BF0D4), fontWeight: FontWeight.w900)),
              ]),
            );
          }),
      ]),
    );
  }

  Widget _topRow() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 0),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.star_rounded, color: Color(0xFFFFB300), size: 22),
              const SizedBox(width: 4),
              Text('${p.stars.values.fold<int>(0, (a, b) => a + b)}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
            ]),
          ),
          const SizedBox(width: 8),
          JadeCounter(value: p.jade),
          const Spacer(),
          IconButton(
            tooltip: 'Hakkında',
            onPressed: () => _go(const AboutScreen()),
            icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
          ),
          IconButton(
            tooltip: 'Başarımlar',
            onPressed: () => _go(const AchievementsScreen()),
            icon: const Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD98A)),
          ),
          IconButton(
            onPressed: () => _go(const SettingsScreen()),
            icon: const Icon(Icons.settings_rounded, color: Colors.white),
          ),
        ]),
      );

  /// Başlık ve etrafında süzülen taşlar.
  Widget _hero(TilePalette palette, double width) {
    const faces = [31, 4, 36, 13, 27, 39, 0, 22];
    return AnimatedBuilder(
      animation: _float,
      builder: (context, _) {
        final t = _float.value * math.pi * 2;
        return LayoutBuilder(builder: (context, cons) {
          final w = cons.maxWidth, h = cons.maxHeight;
          final tw = math.min(64.0, w / 7);
          return Stack(clipBehavior: Clip.none, children: [
            for (var i = 0; i < faces.length; i++)
              Positioned(
                left: w / 2 + math.cos(i / faces.length * math.pi * 2 + t * 0.15) * w * 0.38 - tw / 2,
                top: h * 0.46 + math.sin(i / faces.length * math.pi * 2 + t * 0.15) * h * 0.36 + math.sin(t * 2 + i) * 6 - tw * 0.65,
                child: Transform.rotate(
                  angle: math.sin(t + i * 1.7) * 0.18,
                  child: Opacity(
                    opacity: 0.92,
                    child: TilePreview(face: faces[i], width: tw * (0.8 + 0.2 * ((i * 37) % 5) / 4), palette: palette),
                  ),
                ),
              ),
            Positioned(
              left: w * 0.04,
              bottom: 0,
              child: Mascot(size: math.min(110, w * 0.26), mood: MascotMood.wave),
            ),
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                ShaderMask(
                  shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFFFFF4D6), Color(0xFFFFD98A), Color(0xFFE2A93B)],
                  ).createShader(r),
                  child: Text('Yeşim',
                      style: TextStyle(
                        fontFamily: 'Fraunces',
                        fontSize: math.min(84, w / 4.2),
                        color: Colors.white,
                        height: 1,
                        fontVariations: const [FontVariation('wght', 900), FontVariation('SOFT', 100)],
                        shadows: const [Shadow(color: Color(0x88000000), blurRadius: 18, offset: Offset(0, 6))],
                      )),
                ),
                Text('M A H J O N G',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: math.min(18, w / 22),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 4)),
              ]),
            ),
          ]);
        });
      },
    );
  }

  Widget _menu(Chapter ch) {
    final freeSave = p.savedGame('free');
    final items = <Widget>[
      if (freeSave != null)
        BigButton(
          label: 'Devam et',
          sublabel: '${(freeSave['config'] as Map)['title']} · serbest oyun',
          icon: Icons.play_circle_fill_rounded,
          color: const Color(0xFF2B4C8C),
          onTap: () => _go(GameScreen(config: GameConfig.fromSave(freeSave))),
        ),
      BigButton(
        label: 'Macera',
        sublabel: 'Bölüm ${p.currentLevel} · ${chapterTitle(p.currentLevel)}',
        icon: Icons.map_rounded,
        color: Color(ch.color),
        glow: true,
        onTap: () => _go(const JourneyScreen()),
      ),
      if (p.isUnlocked('wheel'))
        BigButton(
          label: 'Şans Çarkı',
          sublabel: p.canSpin ? 'Bugünkü hediyen seni bekliyor!' : 'Yarın yeniden çevir',
          icon: Icons.casino_rounded,
          color: const Color(0xFFB3362C),
          onTap: () => _go(const WheelScreen()),
        ),
      BigButton(
        label: 'Günlük Bulmaca',
        sublabel: p.dailyDone.contains(_todayKey()) ? 'Bugün tamam · seri ${p.dailyStreak} gün' : 'Bugünün tahtası seni bekliyor',
        icon: Icons.calendar_month_rounded,
        color: const Color(0xFF6A4C93),
        locked: !p.isUnlocked('daily'),
        lockText: '${p.unlockFor('daily')!.level}. bölümde açılır',
        onTap: p.isUnlocked('daily') ? () => _go(const DailyScreen()) : null,
      ),
      BigButton(
        label: 'Oyun Modları',
        sublabel: "Zen, 3'lü Tepsi, Bağla, Serbest Oyun",
        icon: Icons.dashboard_customize_rounded,
        color: const Color(0xFF2B4C8C),
        locked: !p.isUnlocked('freeplay'),
        lockText: '${p.unlockFor('freeplay')!.level}. bölümde açılır',
        onTap: p.isUnlocked('freeplay') ? () => _go(const ModesScreen()) : null,
      ),
      BigButton(
        label: 'Yarış',
        sublabel: 'Aynı tahtada arkadaşlarınla',
        icon: Icons.emoji_events_rounded,
        color: const Color(0xFFB8662E),
        locked: !p.isUnlocked('race'),
        lockText: '${p.unlockFor('race')!.level}. bölümde açılır',
        onTap: p.isUnlocked('race')
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Yarış modu hazırlanıyor.'), behavior: SnackBarBehavior.floating))
            : null,
      ),
      BigButton(
        label: 'Yetenekler',
        sublabel: 'Güçler ve kalıcı yetenekler',
        icon: Icons.auto_awesome_rounded,
        color: const Color(0xFFB8862E),
        onTap: () => _go(const TalentsScreen()),
      ),
      BigButton(
        label: 'Çini Albümü',
        sublabel: 'Parçaları topla, desenleri tamamla',
        icon: Icons.auto_stories_rounded,
        color: const Color(0xFF233F7A),
        onTap: () => _go(const AlbumScreen()),
      ),
      BigButton(
        label: 'Koleksiyon',
        sublabel: 'Taş setleri ve masalar',
        icon: Icons.style_rounded,
        color: const Color(0xFF7A4A6E),
        onTap: () => _go(const CollectionScreen()),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      child: Column(children: [
        if (Progress.festival)
          PopIn(
            child: Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xE62A2010),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2A93B), width: 1.5),
              ),
              child: const Row(children: [
                Icon(Icons.celebration_rounded, color: Color(0xFFFFD98A), size: 30),
                SizedBox(width: 10),
                Expanded(
                  child: Text('Hafta Sonu Festivali: tüm yeşim ödülleri 2 kat!',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
          ),
        if (p.completed >= 2) Padding(padding: const EdgeInsets.only(bottom: 14), child: PopIn(child: _questsCard())),
        for (var i = 0; i < items.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: PopIn(delay: Duration(milliseconds: 120 + i * 90), child: items[i]),
          ),
      ]),
    );
  }
}
