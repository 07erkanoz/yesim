import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../core/levels.dart';

/// Basınca hafifçe çöken, bırakınca yaylanan yuvarlak düğme.
class PressableButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final double size;
  final int? badge;
  final bool locked;
  const PressableButton({super.key, required this.icon, required this.label, this.onTap, this.size = 62, this.badge, this.locked = false});

  @override
  State<PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<PressableButton> {
  bool _down = false;
  bool _hover = false;
  int _taps = 0;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled
            ? (_) {
                setState(() {
                  _down = false;
                  _taps++;
                });
                widget.onTap!();
              }
            : null,
        child: AnimatedScale(
          scale: _down ? 0.88 : (_hover ? 1.06 : 1),
          duration: Duration(milliseconds: _down ? 70 : 260),
          curve: _down ? Curves.easeOut : Curves.elasticOut,
          child: AnimatedOpacity(
            opacity: enabled ? 1 : 0.4,
            duration: const Duration(milliseconds: 200),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Stack(clipBehavior: Clip.none, children: [Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFFFBF0), Color(0xFFE8DCC0)],
                  ),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.35),
                        blurRadius: _down ? 4 : 12,
                        offset: Offset(0, _down ? 2 : 6)),
                  ],
                ),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(_taps),
                  tween: Tween(begin: _taps == 0 ? 1 : 0, end: 1),
                  duration: const Duration(milliseconds: 520),
                  builder: (_, t, ch) => Transform.rotate(
                    angle: math.sin(t * math.pi * 3) * (1 - t) * 0.45,
                    child: Transform.scale(scale: 1 + 0.25 * math.sin(t * math.pi) * (1 - t), child: ch),
                  ),
                  child: Icon(widget.locked ? Icons.lock_rounded : widget.icon, size: widget.size * 0.48, color: const Color(0xFF0E4A3B)),
                ),
              ),
              if (widget.badge != null)
                Positioned(
                  right: -4,
                  top: -4,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (c, a) => ScaleTransition(scale: CurvedAnimation(parent: a, curve: Curves.elasticOut), child: c),
                    child: Container(
                      key: ValueKey(widget.badge),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      constraints: const BoxConstraints(minWidth: 22),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16233A),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2A93B), width: 1.5),
                      ),
                      child: Text(widget.badge! > 0 ? '${widget.badge}' : '+',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Color(0xFFFFD98A), fontSize: 12, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 6),
              if (widget.label.isNotEmpty)
                Text(widget.label,
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: widget.size < 54 ? 11 : (widget.size >= 66 ? 16 : 13))),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Yavaşça nefes alan yeşim masa.
/// Büyük yüzeyli gradyanlar bazı GPU arka uçlarında bantlaştığı için tüm
/// yumuşak geçişler küçük görsellere pişirilip ölçeklenerek çizilir.
class Backdrop extends StatefulWidget {
  final int top, bottom, accent;
  final bool animate;
  final bool quiet;
  final int pattern;
  const Backdrop(
      {super.key, this.top = 0xFF14483F, this.bottom = 0xFF061B19, this.accent = 0xFF3FB89A, this.animate = true, this.quiet = false, this.pattern = 0});

  /// Bölümün sahnesi (durak rengi + desen; her 5 bölümde değişir).
  factory Backdrop.scene(int level, {bool animate = true}) {
    final s = sceneFor(level);
    return Backdrop(top: s.top, bottom: s.bottom, accent: s.accent, pattern: s.pattern, animate: animate);
  }

  @override
  State<Backdrop> createState() => _BackdropState();
}

class _BackdropState extends State<Backdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _a =
      AnimationController(vsync: this, duration: const Duration(seconds: 16));
  late _BackdropArt _art = _BackdropArt(widget.top, widget.bottom, widget.accent, widget.pattern);

  @override
  void initState() {
    super.initState();
    if (widget.animate) _a.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(Backdrop old) {
    super.didUpdateWidget(old);
    if (old.top != widget.top || old.bottom != widget.bottom || old.accent != widget.accent || old.pattern != widget.pattern) {
      _art.dispose();
      _art = _BackdropArt(widget.top, widget.bottom, widget.accent, widget.pattern);
    }
    if (widget.animate && !_a.isAnimating) _a.repeat(reverse: true);
    if (!widget.animate) _a.stop();
  }
  final _clock = Stopwatch()..start();

  @override
  void dispose() {
    _a.dispose();
    _art.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (_, _) => CustomPaint(
          painter: _BackdropPainter(Curves.easeInOut.transform(_a.value), _art, _clock.elapsedMicroseconds / 1e6, widget.quiet)),
    );
  }
}

class _BackdropArt {
  final int top, bottom, accent, kind;
  _BackdropArt(this.top, this.bottom, this.accent, this.kind);

  late final ui.Image base = _bake(48, 48, (c, s) {
    c.drawRect(Offset.zero & s, Paint()
      ..shader = ui.Gradient.linear(Offset.zero, Offset(s.width * 0.4, s.height),
          [Color(top), Color.lerp(Color(top), Color(bottom), 0.5)!, Color(bottom)], const [0, 0.5, 1]));
  });
  late final ui.Image vignette = _bake(64, 64, (c, s) {
    c.drawRect(Offset.zero & s, Paint()
      ..shader = ui.Gradient.radial(s.center(Offset.zero), s.width * 0.72,
          const [Color(0x00000000), Color(0x00000000), Color(0x99000000)], const [0, 0.55, 1]));
  });
  late final ui.Image glowJade = _glow(Color(accent));
  late final ui.Image glowGold = _glow(Color.lerp(Color(accent), const Color(0xFFFFF3D6), 0.55)!);

  ui.Image _glow(Color col) => _bake(64, 64, (c, s) {
        c.drawRect(Offset.zero & s, Paint()
          ..shader = ui.Gradient.radial(s.center(Offset.zero), s.width / 2,
              [col.withValues(alpha: 0.55), col.withValues(alpha: 0.18), col.withValues(alpha: 0)], const [0, 0.45, 1]));
      });

  static ui.Image _bake(int w, int h, void Function(Canvas, Size) paint) {
    final rec = ui.PictureRecorder();
    paint(Canvas(rec), Size(w.toDouble(), h.toDouble()));
    final pic = rec.endRecording();
    final img = pic.toImageSync(w, h);
    pic.dispose();
    return img;
  }

  ui.Picture? _pattern;
  Size _patternSize = Size.zero;

  /// Özgün geometrik desen: sekiz köşeli yıldız kafesi, çok soluk.
  ui.Picture pattern(Size size) {
    if (_pattern != null && _patternSize == size) return _pattern!;
    _pattern?.dispose();
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x18E8D5A8);
    switch (kind % 6) {
      case 1:
        _waves(c, size, p);
      case 2:
        _vines(c, size, p);
      case 3:
        _sky(c, size);
      case 4:
        _hex(c, size, p);
      case 5:
        _kilim(c, size, p);
      default:
        _stars(c, size, p);
    }
    _patternSize = size;
    return _pattern = rec.endRecording();
  }

  void _stars(Canvas c, Size size, Paint p) {
    const cell = 72.0;
    for (var y = -cell; y < size.height + cell; y += cell) {
      for (var x = -cell; x < size.width + cell; x += cell) {
        final ctr = Offset(x + cell / 2, y + cell / 2);
        final star = Path();
        for (var k = 0; k < 16; k++) {
          final a = k * math.pi / 8 + math.pi / 8;
          final r = k.isEven ? cell * 0.36 : cell * 0.24;
          final pt = ctr + Offset(math.cos(a), math.sin(a)) * r;
          k == 0 ? star.moveTo(pt.dx, pt.dy) : star.lineTo(pt.dx, pt.dy);
        }
        star.close();
        c.drawPath(star, p);
        c.drawLine(ctr + Offset(cell * 0.36, 0), ctr + Offset(cell * 0.64, 0), p);
        c.drawLine(ctr + Offset(0, cell * 0.36), ctr + Offset(0, cell * 0.64), p);
      }
    }
  }

  /// Dalgalar: üst üste dizilmiş balık pulu yayları.
  void _waves(Canvas c, Size size, Paint p) {
    const w = 56.0, h = 28.0;
    var row = 0;
    for (var y = -h; y < size.height + h; y += h) {
      final off = row.isEven ? 0.0 : w / 2;
      for (var x = -w; x < size.width + w; x += w) {
        final ctr = Offset(x + off, y);
        for (final r in [w / 2, w / 3, w / 6]) {
          c.drawArc(Rect.fromCircle(center: ctr, radius: r), math.pi, math.pi, false, p);
        }
      }
      row++;
    }
  }

  /// Sarmaşık: kıvrılan dallar ve yapraklar.
  void _vines(Canvas c, Size size, Paint p) {
    const gap = 90.0;
    for (var x = -gap; x < size.width + gap; x += gap) {
      final path = Path()..moveTo(x, -20);
      for (var y = -20.0; y < size.height + 40; y += 60) {
        path.quadraticBezierTo(x + 26, y + 30, x, y + 60);
        // yapraklar
        for (final sg in [-1.0, 1.0]) {
          final base = Offset(x + sg * 6, y + 30);
          final leaf = Path()
            ..moveTo(base.dx, base.dy)
            ..quadraticBezierTo(base.dx + sg * 18, base.dy - 14, base.dx + sg * 28, base.dy - 4)
            ..quadraticBezierTo(base.dx + sg * 14, base.dy + 6, base.dx, base.dy);
          c.drawPath(leaf, p);
        }
      }
      c.drawPath(path, p);
    }
  }

  /// Yıldızlı gece: farklı boyda parlayan noktalar ve takımyıldız çizgileri.
  void _sky(Canvas c, Size size) {
    final rnd = math.Random(5);
    final dot = Paint()..color = const Color(0x33FFF3D6);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..color = const Color(0x14FFF3D6);
    Offset? prev;
    for (var k = 0; k < 160; k++) {
      final pt = Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height);
      final r = rnd.nextDouble() < 0.1 ? 2.2 : 0.6 + rnd.nextDouble();
      c.drawCircle(pt, r, dot);
      if (k % 9 == 0) prev = null;
      if (prev != null && (pt - prev).distance < 220 && k % 3 == 0) c.drawLine(prev, pt, line);
      prev = pt;
    }
  }

  /// Çini altıgenleri.
  void _hex(Canvas c, Size size, Paint p) {
    const r = 34.0;
    final w = math.sqrt(3) * r;
    var row = 0;
    for (var y = -r; y < size.height + r; y += r * 1.5) {
      final off = row.isEven ? 0.0 : w / 2;
      for (var x = -w; x < size.width + w; x += w) {
        final ctr = Offset(x + off, y);
        final hex = Path();
        for (var k = 0; k < 6; k++) {
          final a = math.pi / 6 + k * math.pi / 3;
          final pt = ctr + Offset(math.cos(a), math.sin(a)) * r;
          k == 0 ? hex.moveTo(pt.dx, pt.dy) : hex.lineTo(pt.dx, pt.dy);
        }
        hex.close();
        c.drawPath(hex, p);
        c.drawCircle(ctr, r * 0.28, p);
      }
      row++;
    }
  }

  /// Kilim baklavaları ve basamaklı kenarlar.
  void _kilim(Canvas c, Size size, Paint p) {
    const w = 64.0, h = 80.0;
    for (var y = -h; y < size.height + h; y += h) {
      for (var x = -w; x < size.width + w; x += w) {
        final ctr = Offset(x + w / 2, y + h / 2);
        for (final k in [1.0, 0.62, 0.28]) {
          final d = Path()
            ..moveTo(ctr.dx, ctr.dy - h / 2 * k)
            ..lineTo(ctr.dx + w / 2 * k, ctr.dy)
            ..lineTo(ctr.dx, ctr.dy + h / 2 * k)
            ..lineTo(ctr.dx - w / 2 * k, ctr.dy)
            ..close();
          c.drawPath(d, p);
        }
      }
    }
  }

  void dispose() {
    base.dispose();
    vignette.dispose();
    glowJade.dispose();
    glowGold.dispose();
    _pattern?.dispose();
  }
}

class _BackdropPainter extends CustomPainter {
  final double t;
  final _BackdropArt art;
  final double secs;
  final bool quiet;
  _BackdropPainter(this.t, this.art, this.secs, this.quiet);

  static final _p = Paint()..filterQuality = FilterQuality.medium;

  void _img(Canvas c, ui.Image i, Rect dst) => c.drawImageRect(
      i, Rect.fromLTWH(0.5, 0.5, i.width - 1.0, i.height - 1.0), dst, _p);

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    _img(canvas, art.base, all);
    canvas.drawPicture(art.pattern(size));
    final d = size.longestSide;
    if (quiet) {
      canvas.drawRect(
        all,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(size.width * .3, size.height * .12),
            d * .65,
            [Color(art.accent).withValues(alpha: .16), const Color(0x00000000)],
          ),
      );
    } else {
    _img(canvas, art.glowJade, Rect.fromCircle(
        center: Offset(size.width * (0.25 + 0.35 * t), size.height * (0.3 - 0.1 * t)), radius: d * 0.6));
    _img(canvas, art.glowGold, Rect.fromCircle(
        center: Offset(size.width * (0.85 - 0.25 * t), size.height * (0.85 + 0.05 * t)), radius: d * 0.3));
    }
    // Ateş böcekleri: yavaşça süzülen, yanıp sönen ışık noktaları.
    final fp = Paint()
      ..filterQuality = FilterQuality.medium
      ..blendMode = BlendMode.plus;
    for (var k = 0; k < (quiet ? 0 : 26); k++) {
      final h1 = (k * 0.6180339887) % 1, h2 = (k * 0.7548776662) % 1, h3 = (k * 0.5698402910) % 1;
      final sp = 0.015 + h3 * 0.025;
      final x = (h1 + secs * sp * (h2 > 0.5 ? 1 : -1) + 0.04 * math.sin(secs * 0.7 + k)) % 1;
      final y = (h2 - secs * sp * 0.6 + 0.03 * math.cos(secs * 0.5 + k * 1.3)) % 1;
      final blink = math.pow(0.5 + 0.5 * math.sin(secs * (0.8 + h3 * 1.6) + k * 2.1), 3).toDouble();
      final rad = (4 + h3 * 7) * (0.6 + 0.4 * blink);
      fp.color = Color.fromRGBO(255, 255, 255, 0.15 + 0.55 * blink);
      canvas.drawImageRect(k.isEven ? art.glowGold : art.glowJade, const Rect.fromLTWH(0, 0, 64, 64),
          Rect.fromCircle(center: Offset(x * size.width, y * size.height), radius: rad * 3), fp);
    }
    _img(canvas, art.vignette, all.inflate(d * 0.05));
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.art != art || old.secs != secs || old.quiet != quiet;
}

/// Yumuşak solma + hafif büyüme ile sayfa geçişi.
Route<T> fadeRoute<T>(Widget page) => PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, a, _, child) {
        final c = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: c,
          child: ScaleTransition(scale: Tween(begin: 1.04, end: 1.0).animate(c), child: child),
        );
      },
    );

/// İçeriği yaylanarak açar.
class PopIn extends StatelessWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  const PopIn({super.key, required this.child, this.delay = Duration.zero, this.duration = const Duration(milliseconds: 480)});

  @override
  Widget build(BuildContext context) {
    final total = delay + duration;
    final start = delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      builder: (_, v, ch) {
        final t = ((v - start) / (1 - start)).clamp(0.0, 1.0);
        final e = Curves.easeOutBack.transform(t);
        return Opacity(opacity: t.clamp(0.0, 1.0), child: Transform.scale(scale: 0.7 + 0.3 * e, child: ch));
      },
      child: child,
    );
  }
}

/// Yeşim taşı simgesi (oyun içi para birimi).
class JadeGem extends StatelessWidget {
  final double size;
  const JadeGem({super.key, this.size = 22});
  @override
  Widget build(BuildContext context) => CustomPaint(size: Size(size, size), painter: _GemPainter());
}

class _GemPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final outline = Path()
      ..moveTo(w * 0.5, h * 0.02)
      ..lineTo(w * 0.95, h * 0.35)
      ..lineTo(w * 0.5, h * 0.98)
      ..lineTo(w * 0.05, h * 0.35)
      ..close();
    c.drawPath(outline, Paint()..color = const Color(0xFF0B4234));
    final facets = [
      (Path()..moveTo(w * 0.5, h * 0.08)..lineTo(w * 0.86, h * 0.36)..lineTo(w * 0.5, h * 0.42)..close(), const Color(0xFF5FD3B0)),
      (Path()..moveTo(w * 0.5, h * 0.08)..lineTo(w * 0.14, h * 0.36)..lineTo(w * 0.5, h * 0.42)..close(), const Color(0xFF9BF0D4)),
      (Path()..moveTo(w * 0.14, h * 0.36)..lineTo(w * 0.5, h * 0.42)..lineTo(w * 0.5, h * 0.9)..close(), const Color(0xFF2E9A7E)),
      (Path()..moveTo(w * 0.86, h * 0.36)..lineTo(w * 0.5, h * 0.42)..lineTo(w * 0.5, h * 0.9)..close(), const Color(0xFF1C7560)),
    ];
    for (final (p, col) in facets) {
      c.drawPath(p, Paint()..color = col);
    }
    c.drawCircle(Offset(w * 0.38, h * 0.26), w * 0.06, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Yeşim sayacı rozeti; değer değişince sayarak ilerler.
class JadeCounter extends StatelessWidget {
  final int value;
  final double size;
  const JadeCounter({super.key, required this.value, this.size = 22});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(8, 4, 12, 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.28),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0x5596F0D4)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        JadeGem(size: size),
        const SizedBox(width: 6),
        TweenAnimationBuilder<double>(
          tween: Tween(end: value.toDouble()),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => Text('${v.round()}',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: size * 0.75,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ),
      ]),
    );
  }
}

/// Büyük, parlak, basınca çöken hap düğme.
class BigButton extends StatefulWidget {
  final String label;
  final String? sublabel;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  final bool locked;
  final String? lockText;
  final bool glow;
  final bool compact;
  const BigButton({
    super.key,
    required this.label,
    this.sublabel,
    required this.icon,
    this.color = const Color(0xFF2E9A7E),
    this.onTap,
    this.locked = false,
    this.lockText,
    this.glow = false,
    this.compact = false,
  });

  @override
  State<BigButton> createState() => _BigButtonState();
}

class _BigButtonState extends State<BigButton> with SingleTickerProviderStateMixin {
  bool _down = false;
  late final AnimationController _shine =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));

  @override
  void initState() {
    super.initState();
    if (widget.glow) _shine.repeat();
  }

  @override
  void dispose() {
    _shine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Tek palet: ana düğme dolu yeşim/durak rengi + altın çerçeve; diğerleri
    // koyu yeşim cam + renkli simge diski.
    final primary = widget.glow && !widget.locked;
    final compact = widget.compact;
    final col = widget.locked
        ? const Color(0xFF3A4548)
        : primary
            ? Color.lerp(widget.color, const Color(0xFF0E4A3B), 0.25)!
            : compact ? const Color(0xED103428) : const Color(0xE60C2E28);
    final dark = widget.locked ? const Color(0xFF1E2426) : Color.lerp(primary ? col : const Color(0xFF0C2E28), Colors.black, 0.45)!;
    final disk = widget.locked ? const Color(0xFF55605F) : (primary ? Colors.white.withValues(alpha: 0.18) : widget.color);
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        widget.onTap?.call();
      },
      child: AnimatedScale(
        scale: _down ? 0.95 : 1,
        duration: Duration(milliseconds: _down ? 70 : 300),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: AnimatedBuilder(
          animation: _shine,
          builder: (_, child) => Container(
            padding: compact
                ? const EdgeInsets.fromLTRB(13, 7, 12, 7)
                : const EdgeInsets.fromLTRB(16, 14, 18, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(compact ? 13 : 22),
              color: col,
              border: Border.all(
                  color: primary ? const Color(0xFFE2A93B) : const Color(0x66FFD98A), width: primary ? 2 : 1.2),
              boxShadow: [
                BoxShadow(color: dark, offset: Offset(0, _down ? 2 : compact ? 2 : 5)),
                if (primary)
                  BoxShadow(
                      color: const Color(0xFFE2A93B).withValues(alpha: 0.25 + 0.2 * (0.5 + 0.5 * _sin(_shine.value))),
                      blurRadius: 22),
              ],
            ),
            child: child,
          ),
          child: Row(children: [
            Container(
              width: compact ? 30 : 44,
              height: compact ? 32 : 44,
              decoration: compact ? null : BoxDecoration(
                color: disk,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0x66FFD98A)),
              ),
              child: Icon(widget.locked ? Icons.lock_rounded : widget.icon,
                  color: compact ? const Color(0xFFF4D89B) : Colors.white, size: compact ? 23 : 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.label,
                    style: TextStyle(color: compact ? const Color(0xFFFFF0CC) : Colors.white,
                        fontFamily: compact ? 'Fraunces' : null, fontSize: compact ? 16 : 20, fontWeight: FontWeight.w900)),
                if (widget.sublabel != null || (widget.locked && widget.lockText != null))
                  Text(widget.locked ? widget.lockText! : widget.sublabel!,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: compact ? 11 : 13, fontWeight: FontWeight.w600)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: const Color(0xFFF4D89B), size: compact ? 23 : 30),
          ]),
        ),
      ),
    );
  }

  static double _sin(double t) => math.sin(t * math.pi * 2);
}

/// Parlak, nabız atan güç düğmesi; stok rozeti ile.
class PowerButton extends StatefulWidget {
  final dynamic def; // PowerDef
  final int count;
  final double size;
  final VoidCallback onTap;
  const PowerButton({super.key, required this.def, required this.count, required this.onTap, this.size = 50});

  @override
  State<PowerButton> createState() => _PowerButtonState();
}

class _PowerButtonState extends State<PowerButton> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  bool _down = false;

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color col = widget.def.color as Color;
    final s = widget.size;
    return GestureDetector(
      onTapDown: (_) => setState(() => _down = true),
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) {
        setState(() => _down = false);
        _a.forward(from: 0);
        widget.onTap();
      },
      child: Tooltip(
        message: '${widget.def.name}: ${widget.def.description}',
        child: AnimatedBuilder(
          animation: _a,
          builder: (_, child) {
            final t = _a.value;
            return Transform.scale(
              scale: (_down ? 0.88 : 1) * (1 + 0.3 * math.sin(t * math.pi) * (1 - t)),
              child: Transform.rotate(angle: math.sin(t * math.pi * 4) * 0.25 * (1 - t), child: child),
            );
          },
          child: Stack(clipBehavior: Clip.none, children: [
            Container(
              width: s,
              height: s,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFFBF0),
                border: Border.all(color: col, width: 2.5),
                boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 8, offset: Offset(0, 4))],
              ),
              child: Icon(widget.def.icon as IconData, color: col, size: s * 0.56),
            ),
            Positioned(
              right: -5,
              bottom: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFF16233A),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE2A93B), width: 1.5),
                ),
                child: Text(widget.count > 0 ? '${widget.count}' : '+',
                    style: const TextStyle(color: Color(0xFFFFD98A), fontSize: 12, fontWeight: FontWeight.w900)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Geniş ekranda (masaüstü, tablet yatay) içeriği okunaklı bir sütuna sınırlar;
/// dar ekranda hiçbir şey değiştirmez.
class ContentWidth extends StatelessWidget {
  final double max;
  final Widget child;
  const ContentWidth({super.key, this.max = 720, required this.child});

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(constraints: BoxConstraints(maxWidth: max), child: child),
      );
}
