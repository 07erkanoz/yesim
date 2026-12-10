import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/levels.dart';
import '../state/progress.dart';
import '../core/stories.dart';
import 'game_screen.dart';
import 'mascot.dart';
import 'talents_screen.dart';
import 'widgets.dart';

/// Macera haritası: alttan yukarı kıvrılan yol, bölüm düğümleri, durak afişleri.
class JourneyScreen extends StatefulWidget {
  const JourneyScreen({super.key});

  @override
  State<JourneyScreen> createState() => _JourneyScreenState();
}

class _JourneyScreenState extends State<JourneyScreen> with TickerProviderStateMixin {
  /// Az önce açılan bölüm için kilit kırılma animasyonu.
  late final AnimationController _unlock =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2000), value: 1);
  int? _justUnlocked;

  static const double rowH = 104;
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  final _scroll = ScrollController();
  Progress get p => Progress.instance;

  int get _shown => ((p.currentLevel ~/ levelsPerChapter) + 2) * levelsPerChapter;

  @override
  void initState() {
    super.initState();
    p.addListener(_changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrent(animate: false);
      Future<void>.delayed(const Duration(milliseconds: 500), _maybeStory);
    });
    // Geliştirme: YESIM_UNLOCK=1 kilit kırılma animasyonunu oynatır.
    if (Platform.environment['YESIM_UNLOCK'] == '1') {
      _justUnlocked = p.currentLevel;
      _unlock.value = 0;
      Future<void>.delayed(const Duration(milliseconds: 800), () => _unlock.forward(from: 0));
    }
  }

  /// Durak numarası (turlar dahil artan).
  int get _stop => (p.currentLevel - 1) ~/ levelsPerChapter;
  bool _story = false;

  /// Yeni durağa ilk gelişte Yeşo hikâyeyi anlatır.
  void _maybeStory() {
    if (!mounted) return;
    if (!p.storiesSeen.contains(_stop)) setState(() => _story = true);
  }

  String get _storyText {
    final idx = _stop % chapterStories.length;
    final tour = tourOf(p.currentLevel);
    if (tour > 1 && idx == 0) return masterTourLine;
    return chapterStories[idx];
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  void _scrollToCurrent({bool animate = true}) {
    if (!_scroll.hasClients) return;
    final target = ((p.currentLevel - 3) * rowH + _bannersBefore(p.currentLevel) * 90.0)
        .clamp(0.0, _scroll.position.maxScrollExtent);
    if (animate) {
      _scroll.animateTo(target, duration: const Duration(milliseconds: 700), curve: Curves.easeOutCubic);
    } else {
      _scroll.jumpTo(target);
    }
  }

  int _bannersBefore(int level) => (level - 1) ~/ levelsPerChapter + 1;

  @override
  void dispose() {
    p.removeListener(_changed);
    _pulse.dispose();
    _unlock.dispose();
    _scroll.dispose();
    super.dispose();
  }

  double _xFor(int n, double w) => w / 2 + math.sin(n * 0.85) * w * 0.27;

  Future<void> _play(int n) async {
    final before = p.completed;
    await Navigator.of(context).push(fadeRoute(GameScreen(config: GameConfig.level(n))));
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToCurrent());
    if (p.completed > before) {
      _justUnlocked = p.currentLevel;
      _unlock.value = 0;
      Future<void>.delayed(const Duration(milliseconds: 650), () {
        if (mounted) _unlock.forward(from: 0);
      });
      // Kilit açıldıktan sonra yeni durağın hikâyesi
      Future<void>.delayed(const Duration(milliseconds: 2900), _maybeStory);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ch = chapterOf(p.currentLevel);
    // Alttan yukarı: liste ters çevrilmiş; her durağın başında afiş.
    final items = <Widget>[];
    for (var n = 1; n <= _shown; n++) {
      if ((n - 1) % levelsPerChapter == 0) items.add(_banner(chapterOf(n), n));
      items.add(_node(n));
    }
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 12, 0),
              child: Row(children: [
                IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                ),
                const Text('Macera', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
                const Spacer(),
                IconButton(
                  tooltip: 'Yetenekler',
                  onPressed: () => Navigator.of(context).push(fadeRoute(const TalentsScreen())),
                  icon: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFFFD98A)),
                ),
                _stock(Icons.lightbulb_rounded, p.hints),
                const SizedBox(width: 6),
                _stock(Icons.shuffle_rounded, p.shuffles),
                const SizedBox(width: 6),
                JadeCounter(value: p.jade, size: 20),
              ]),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                reverse: true,
                padding: const EdgeInsets.only(bottom: 40, top: 60),
                children: items,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 14),
              child: Row(children: [
                GestureDetector(
                  onTap: () => setState(() => _story = true),
                  child: const Mascot(size: 74, mood: MascotMood.wave),
                ),
                const SizedBox(width: 6),
                Expanded(child: BigButton(
                label: 'Oyna · Bölüm ${p.currentLevel}',
                sublabel: chapterTitle(p.currentLevel),
                icon: Icons.play_arrow_rounded,
                color: Color(ch.color),
                glow: true,
                onTap: () => _play(p.currentLevel),
              )),
              ]),
            ),
          ]),
        ),
        if (_story)
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeStory,
              child: Container(
                color: Colors.black.withValues(alpha: 0.5),
                alignment: Alignment.bottomCenter,
                padding: const EdgeInsets.fromLTRB(12, 0, 16, 120),
                child: PopIn(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('${_stop % chapters.length + 1}. Durak · ${chapterTitle(p.currentLevel)}',
                        style: const TextStyle(color: Color(0xFFFFD98A), fontSize: 18, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10),
                    MascotSays(
                      text: _storyText,
                      size: 130,
                      action: FilledButton(
                        onPressed: _closeStory,
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF1C7560)),
                        child: const Text('Haydi!', style: TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  void _closeStory() {
    p.update((p) => p.storiesSeen.add(_stop));
    setState(() => _story = false);
  }

  Widget _stock(IconData icon, int n) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: const Color(0xFFFFD98A), size: 16),
          const SizedBox(width: 3),
          Text('$n', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        ]),
      );

  Widget _banner(Chapter c, int first) {
    final locked = first > p.currentLevel;
    return Container(
      height: 90,
      alignment: Alignment.center,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        decoration: BoxDecoration(
          color: Color.lerp(Color(c.color), Colors.black, 0.25)!.withValues(alpha: locked ? 0.35 : 0.95),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white24),
          boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 14, offset: Offset(0, 6))],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${(first - 1) ~/ levelsPerChapter + 1}. Durak · ${chapterTitle(first)}',
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w900)),
          Text(c.subtitle, style: const TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
        ]),
      ),
    );
  }

  Widget _node(int n) {
    final opening = n == _justUnlocked && _unlock.value < 1;
    if (opening) {
      return AnimatedBuilder(animation: _unlock, builder: (_, _) => _nodeBody(n, _unlock.value));
    }
    return _nodeBody(n, 1);
  }

  /// [u]: açılma animasyonu ilerlemesi (1 = durgun).
  Widget _nodeBody(int n, double u) {
    final done = n <= p.completed;
    final opening = u < 1;
    final lockPhase = opening && u < 0.42;
    final current = n == p.currentLevel && !lockPhase;
    final locked = n > p.currentLevel || lockPhase;
    final stars = p.stars[n] ?? 0;
    final c = Color(chapterOf(n).color);
    final chest = n % 5 == 0;
    Unlock? unlock;
    for (final u in unlocks) {
      if (u.level == n) unlock = u;
    }
    return SizedBox(
      height: rowH,
      child: LayoutBuilder(builder: (context, cons) {
        final w = cons.maxWidth;
        final x = _xFor(n, w), xPrev = _xFor(n - 1, w);
        return Stack(clipBehavior: Clip.none, children: [
          // Bir önceki düğüme bağlayan yol (aşağıda)
          if (n > 1)
            Positioned.fill(
              child: CustomPaint(
                  painter: _PathPainter(Offset(x, rowH / 2), Offset(xPrev, rowH * 1.5), done || opening, c,
                      progress: opening ? (u / 0.4).clamp(0.0, 1.0) : 1)),
            ),
          Positioned(
            left: x - 36,
            top: rowH / 2 - 36,
            child: GestureDetector(
              onTap: locked ? null : () => _play(n),
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, child) {
                  final s = current ? 1 + 0.07 * math.sin(_pulse.value * math.pi * 2) : 1.0;
                  return Transform.scale(scale: s, child: child);
                },
                child: Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                  if (current)
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (_, _) => Container(
                        width: 72 + 40 * _pulse.value,
                        height: 72 + 40 * _pulse.value,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: c.withValues(alpha: 1 - _pulse.value), width: 4),
                        ),
                      ),
                    ),
                  if (opening && u >= 0.42)
                    for (var k = 0; k < 12; k++)
                      Builder(builder: (_) {
                        final e = ((u - 0.42) / 0.45).clamp(0.0, 1.0);
                        final a = k / 12 * math.pi * 2;
                        return Transform.translate(
                          offset: Offset(math.cos(a), math.sin(a)) * (30 + e * 60),
                          child: Opacity(
                            opacity: 1 - e,
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(color: Color(0xFFFFD98A), shape: BoxShape.circle),
                            ),
                          ),
                        );
                      }),
                  Transform.rotate(
                    angle: lockPhase ? math.sin(u * 60) * 0.18 * (u / 0.42) : 0,
                    child: Transform.scale(
                      scale: opening && !lockPhase ? 0.6 + 0.4 * Curves.elasticOut.transform(((u - 0.42) / 0.58).clamp(0.0, 1.0)) : 1,
                      child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        center: const Alignment(-0.3, -0.4),
                        colors: locked
                            ? const [Color(0xFF6B7780), Color(0xFF3A444C)]
                            : [Color.lerp(c, Colors.white, 0.35)!, c, Color.lerp(c, Colors.black, 0.4)!],
                      ),
                      border: Border.all(
                          color: done ? const Color(0xFFFFD98A) : Colors.white.withValues(alpha: 0.5), width: done ? 3.5 : 2),
                      boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 5))],
                    ),
                    alignment: Alignment.center,
                    child: locked
                        ? const Icon(Icons.lock_rounded, color: Colors.white54, size: 26)
                        : Text('$n',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                                shadows: [Shadow(color: Colors.black38, blurRadius: 4, offset: Offset(0, 2))])),
                  ),
                    ),
                  ),
                  // Kırılan kilidin iki yarısı
                  if (opening && u >= 0.42 && u < 0.95)
                    for (final side in [-1.0, 1.0])
                      Builder(builder: (_) {
                        final e = Curves.easeOutCubic.transform(((u - 0.42) / 0.5).clamp(0.0, 1.0));
                        return Transform.translate(
                          offset: Offset(side * e * 50, -e * 30 + e * e * 70),
                          child: Transform.rotate(
                            angle: side * e * 1.2,
                            child: Opacity(
                              opacity: 1 - e,
                              child: ClipRect(
                                clipper: _HalfClip(side < 0),
                                child: const Icon(Icons.lock_rounded, color: Color(0xFFFFD98A), size: 34),
                              ),
                            ),
                          ),
                        );
                      }),
                  if (done)
                    Positioned(
                      bottom: -12,
                      child: Row(children: [
                        for (var i = 0; i < 3; i++)
                          Transform.translate(
                            offset: Offset(0, i == 1 ? 3 : 0),
                            child: Icon(Icons.star_rounded,
                                size: 22,
                                color: i < stars ? const Color(0xFFFFB300) : Colors.white24,
                                shadows: const [Shadow(color: Colors.black54, blurRadius: 3)]),
                          ),
                      ]),
                    ),
                  if (levelSpec(n).type != LevelType.normal && levelSpec(n).type != LevelType.treasure)
                    Positioned(
                      left: -18,
                      bottom: -6,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16233A),
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFE2A93B), width: 1.5),
                        ),
                        child: Icon(levelTypeIcon(levelSpec(n).type), size: 16, color: const Color(0xFFFFD98A)),
                      ),
                    ),
                  if (chest)
                    Positioned(
                      right: -22,
                      top: -6,
                      child: Icon(done ? Icons.redeem_rounded : Icons.card_giftcard_rounded,
                          color: done ? Colors.white38 : const Color(0xFFFFC94A),
                          size: 28,
                          shadows: const [Shadow(color: Colors.black54, blurRadius: 4)]),
                    ),
                  if (unlock != null && !done)
                    Positioned(
                      left: -30,
                      top: -8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: const Color(0xFFFFD98A), borderRadius: BorderRadius.circular(8)),
                        child: Text(unlock.title,
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Color(0xFF5A3A00))),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ]);
      }),
    );
  }
}

class _HalfClip extends CustomClipper<Rect> {
  final bool left;
  _HalfClip(this.left);
  @override
  Rect getClip(Size s) => left ? Rect.fromLTWH(0, 0, s.width / 2, s.height) : Rect.fromLTWH(s.width / 2, 0, s.width / 2, s.height);
  @override
  bool shouldReclip(_HalfClip o) => o.left != left;
}

class _PathPainter extends CustomPainter {
  final Offset a, b;
  final bool done;
  final Color color;

  /// Altın tozunun yolu doldurma oranı (alttan, önceki bölümden başlar).
  final double progress;
  _PathPainter(this.a, this.b, this.done, this.color, {this.progress = 1});

  @override
  void paint(Canvas canvas, Size size) {
    final mid = Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(a.dx, mid.dy, mid.dx, mid.dy)
      ..quadraticBezierTo(b.dx, mid.dy, b.dx, b.dy);
    canvas.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = Colors.black.withValues(alpha: 0.25));
    // Noktalı yol
    final metric = path.computeMetrics().first;
    final gold = Paint()..color = const Color(0xFFFFD98A);
    final dim = Paint()..color = Colors.white.withValues(alpha: 0.35);
    final from = metric.length * (1 - progress);
    for (var d = 0.0; d < metric.length; d += 14) {
      final t = metric.getTangentForOffset(d);
      if (t == null) continue;
      final lit = done && d >= from;
      canvas.drawCircle(t.position, lit ? 4 : 3, lit ? gold : dim);
    }
    if (progress > 0 && progress < 1) {
      final head = metric.getTangentForOffset(from);
      if (head != null) {
        canvas.drawCircle(head.position, 16, Paint()
          ..color = const Color(0x88FFE082)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
        canvas.drawCircle(head.position, 6, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(_PathPainter o) => o.a != a || o.b != b || o.done != done || o.progress != progress;
}
