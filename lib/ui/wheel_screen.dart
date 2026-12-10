import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../audio/sfx.dart';
import '../state/progress.dart';
import 'widgets.dart';

class _Prize {
  final String label;
  final IconData icon;
  final Color color;
  final int weight;
  final void Function(Progress p) grant;
  const _Prize(this.label, this.icon, this.color, this.weight, this.grant);
}

void _power(Progress p, String id, int n) {
  final usable = p.powerUnlocked(id) ? id : (p.powerUnlocked('lightning') ? 'lightning' : null);
  if (usable == null) {
    p.hints += n;
  } else {
    p.powerCounts[usable] = p.power(usable) + n;
  }
}

final _prizes = <_Prize>[
  _Prize('20 Yeşim', Icons.diamond_rounded, const Color(0xFF1F7A63), 24, (p) => p.jade += 20),
  _Prize('İpucu', Icons.lightbulb_rounded, const Color(0xFFC9932A), 15, (p) => p.hints += 1),
  _Prize('40 Yeşim', Icons.diamond_rounded, const Color(0xFF2B4C8C), 14, (p) => p.jade += 40),
  _Prize('Yıldırım', Icons.bolt_rounded, const Color(0xFFB3362C), 10, (p) => _power(p, 'lightning', 1)),
  _Prize('Karıştır', Icons.shuffle_rounded, const Color(0xFF1F7A63), 12, (p) => p.shuffles += 1),
  _Prize('Fener', Icons.light_rounded, const Color(0xFFC9932A), 9, (p) => _power(p, 'lantern', 1)),
  _Prize('2 Güç', Icons.auto_awesome_rounded, const Color(0xFF2B4C8C), 6, (p) {
    _power(p, 'lightning', 1);
    _power(p, 'hourglass', 1);
  }),
  _Prize('BÜYÜK ÖDÜL\n150 Yeşim', Icons.emoji_events_rounded, const Color(0xFF7A1E16), 2, (p) => p.jade += 150),
];

/// Günlük şans çarkı.
class WheelScreen extends StatefulWidget {
  const WheelScreen({super.key});

  @override
  State<WheelScreen> createState() => _WheelScreenState();
}

class _WheelScreenState extends State<WheelScreen> with TickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(vsync: this, duration: const Duration(milliseconds: 5200));
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
  double _from = 0, _to = 0;
  int _lastTick = 0;
  int? _won;
  Progress get p => Progress.instance;

  @override
  void initState() {
    super.initState();
    _spin.addListener(_onSpinTick);
    _spin.addStatusListener((s) {
      if (s == AnimationStatus.completed) _finish();
    });
    if (Platform.environment['YESIM_DEMO'] == 'spin') {
      Future<void>.delayed(const Duration(milliseconds: 600), _go);
    }
  }

  double get _angle => _from + (_to - _from) * Curves.easeOutQuart.transform(_spin.value);

  void _onSpinTick() {
    // Dilim sınırından her geçişte tık sesi
    final seg = (_angle / (2 * math.pi / _prizes.length)).floor();
    if (seg != _lastTick) {
      _lastTick = seg;
      Sfx.instance.deal();
    }
    setState(() {});
  }

  void _go() {
    if (_spin.isAnimating || !p.canSpin) return;
    // Ağırlıklı seçim
    final total = _prizes.fold<int>(0, (a, b) => a + b.weight);
    var r = math.Random().nextInt(total);
    var idx = 0;
    for (var i = 0; i < _prizes.length; i++) {
      r -= _prizes[i].weight;
      if (r < 0) {
        idx = i;
        break;
      }
    }
    final seg = 2 * math.pi / _prizes.length;
    // Seçilen dilimin ortası tepedeki işaretçiye gelsin
    final target = -(idx * seg + seg / 2);
    final base = _from - (_from % (2 * math.pi));
    _to = base + 6 * 2 * math.pi + (target % (2 * math.pi)) + (math.Random().nextDouble() - 0.5) * seg * 0.6;
    _won = idx;
    final n = DateTime.now();
    p.update((p) => p.lastSpin = '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}');
    _spin.forward(from: 0);
  }

  void _finish() {
    final pr = _prizes[_won!];
    p.update(pr.grant);
    Sfx.instance.win();
    setState(() {});
  }

  @override
  void dispose() {
    _spin.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final done = _spin.isCompleted && _won != null;
    final canSpin = p.canSpin && !_spin.isAnimating;
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Text('Şans Çarkı', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              const Spacer(),
              JadeCounter(value: p.jade),
              const SizedBox(width: 12),
            ]),
            Expanded(
              child: LayoutBuilder(builder: (context, cons) {
                final size = math.min(cons.maxWidth - 40, cons.maxHeight - 160).clamp(200.0, 460.0);
                return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  SizedBox(
                    width: size,
                    height: size + 30,
                    child: Stack(alignment: Alignment.topCenter, children: [
                      Positioned(
                        top: 24,
                        child: AnimatedBuilder(
                          animation: _idle,
                          builder: (_, _) => Transform.rotate(
                            angle: _angle + (_spin.isAnimating || done ? 0 : math.sin(_idle.value * math.pi * 2) * 0.05),
                            child: CustomPaint(size: Size.square(size), painter: _WheelPainter()),
                          ),
                        ),
                      ),
                      // İşaretçi: dilim geçişlerinde tıklar gibi sallanır
                      Transform.rotate(
                        angle: _spin.isAnimating ? math.sin(_angle * _prizes.length) * 0.25 : 0,
                        alignment: Alignment.topCenter,
                        child: const Icon(Icons.arrow_drop_down_rounded, size: 72, color: Color(0xFFFFD54F),
                            shadows: [Shadow(color: Colors.black54, blurRadius: 8)]),
                      ),
                      Positioned(
                        top: 24 + size / 2 - 34,
                        child: GestureDetector(
                          onTap: _go,
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: canSpin ? const Color(0xFFE53935) : const Color(0xFF6B5A60),
                              border: Border.all(color: const Color(0xFFFFD54F), width: 4),
                              boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 10)],
                            ),
                            alignment: Alignment.center,
                            child: const Text('ÇEVİR',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 13)),
                          ),
                        ),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  if (done)
                    PopIn(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFFBF0),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFFFFD54F), width: 2),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(_prizes[_won!].icon, color: _prizes[_won!].color, size: 36),
                          const SizedBox(width: 10),
                          Text('Kazandın: ${_prizes[_won!].label.replaceAll('\n', ' ')}',
                              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: Color(0xFF16233A))),
                        ]),
                      ),
                    )
                  else
                    Text(
                        p.canSpin
                            ? 'Ortadaki düğmeye dokun!'
                            : (_spin.isAnimating ? 'Dönüyor…' : 'Yarın yeniden çevirebilirsin.'),
                        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                ]);
              }),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _WheelPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final n = _prizes.length;
    final seg = 2 * math.pi / n;
    // Dış altın halka
    canvas.drawCircle(c, r, Paint()..color = const Color(0xFFB8862E));
    canvas.drawCircle(c, r - 6, Paint()..color = const Color(0xFFFFD54F));
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + i * seg;
      final col = _prizes[i].color;
      canvas.drawArc(Rect.fromCircle(center: c, radius: r - 12), start, seg, true, Paint()..color = col);
      canvas.drawArc(Rect.fromCircle(center: c, radius: r - 12), start, seg, true, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = const Color(0xFFFFF3D6));
      // Simge ve yazı dilimin ortasında, merkeze dönük
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(start + seg / 2 + math.pi / 2);
      final icon = _prizes[i].icon;
      final ip = TextPainter(
        text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: r * 0.2, color: Colors.white)),
        textDirection: TextDirection.ltr,
      )..layout();
      ip.paint(canvas, Offset(-ip.width / 2, -r * 0.82));
      final tp = TextPainter(
        text: TextSpan(
            text: _prizes[i].label,
            style: TextStyle(color: Colors.white, fontSize: r * 0.075, fontWeight: FontWeight.w900, height: 1.1)),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: r * 0.5);
      tp.paint(canvas, Offset(-tp.width / 2, -r * 0.58));
      canvas.restore();
    }
    // Ampuller
    for (var k = 0; k < n * 2; k++) {
      final a = k * math.pi / n;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * (r - 6), 4, Paint()..color = Colors.white);
    }
    canvas.drawCircle(c, r * 0.2, Paint()..color = const Color(0xFFB8862E));
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

