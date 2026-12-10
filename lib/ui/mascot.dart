import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum MascotMood { idle, talk, happy, wave }

/// Yeşo: oyunun rehberi, yeşim kabuklu küçük kaplumbağa.
class Mascot extends StatefulWidget {
  final double size;
  final MascotMood mood;
  const Mascot({super.key, this.size = 120, this.mood = MascotMood.idle});

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with SingleTickerProviderStateMixin {
  late final AnimationController _a = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        builder: (_, _) => CustomPaint(
          size: Size(widget.size, widget.size * 0.9),
          painter: _MascotPainter(_a.value * 4, widget.mood),
        ),
      );
}

class _MascotPainter extends CustomPainter {
  final double t; // saniye (0..4 döngü)
  final MascotMood mood;
  _MascotPainter(this.t, this.mood);

  static const _jade = Color(0xFF2E9A7E);
  static const _jadeDark = Color(0xFF0E4A3B);
  static const _skin = Color(0xFF8FD3A8);
  static const _skinDark = Color(0xFF4E9E74);
  static const _gold = Color(0xFFE2A93B);
  static const _ink = Color(0xFF16233A);

  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    // Salınım ve (mutluysa) zıplama
    final bob = math.sin(t * math.pi) * w * 0.015;
    final hop = mood == MascotMood.happy ? -(math.sin(t * math.pi * 2)).abs() * w * 0.08 : 0.0;
    c.save();
    c.translate(0, bob + hop);
    // Gölge
    c.drawOval(Rect.fromCenter(center: Offset(w * 0.5, s.height * 0.92 - hop), width: w * 0.7, height: w * 0.08),
        Paint()..color = const Color(0x33000000));
    // Ayaklar
    final leg = Paint()..color = _skin;
    for (final x in [0.28, 0.72]) {
      c.drawOval(Rect.fromCenter(center: Offset(w * x, s.height * 0.8), width: w * 0.16, height: w * 0.13), leg);
    }
    // Kuyruk
    c.drawPath(
        Path()
          ..moveTo(w * 0.12, s.height * 0.68)
          ..quadraticBezierTo(w * 0.02, s.height * 0.7, w * 0.06, s.height * 0.6)
          ..close(),
        leg);
    // Kabuk: yeşim kubbe + altıgen desen + altın kenar
    final shell = Rect.fromLTWH(w * 0.1, s.height * 0.3, w * 0.72, s.height * 0.5);
    final shellPath = Path()
      ..moveTo(shell.left, shell.bottom - shell.height * 0.15)
      ..cubicTo(shell.left, shell.top - shell.height * 0.15, shell.right, shell.top - shell.height * 0.15, shell.right,
          shell.bottom - shell.height * 0.15)
      ..quadraticBezierTo(shell.center.dx, shell.bottom + shell.height * 0.05, shell.left, shell.bottom - shell.height * 0.15)
      ..close();
    c.drawPath(shellPath, Paint()..color = _jade);
    c.save();
    c.clipPath(shellPath);
    c.drawCircle(Offset(shell.left + shell.width * 0.3, shell.top + shell.height * 0.2), shell.width * 0.35,
        Paint()..color = const Color(0x33FFFFFF));
    final hexP = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.014
      ..color = _gold.withValues(alpha: 0.85);
    final r = shell.width * 0.13;
    for (var row = 0; row < 3; row++) {
      for (var col = -1; col < 5; col++) {
        final cx = shell.left + shell.width * 0.12 + col * r * 1.75 + (row.isOdd ? r * 0.87 : 0);
        final cy = shell.top + shell.height * 0.22 + row * r * 1.5;
        final hex = Path();
        for (var k = 0; k < 6; k++) {
          final a = math.pi / 6 + k * math.pi / 3;
          final p = Offset(cx + math.cos(a) * r, cy + math.sin(a) * r);
          k == 0 ? hex.moveTo(p.dx, p.dy) : hex.lineTo(p.dx, p.dy);
        }
        c.drawPath(hex..close(), hexP);
      }
    }
    c.restore();
    c.drawPath(shellPath, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.025
      ..color = _jadeDark);
    // Kabuk alt şeridi
    c.drawPath(
        Path()
          ..moveTo(shell.left + w * 0.02, shell.bottom - shell.height * 0.16)
          ..quadraticBezierTo(shell.center.dx, shell.bottom + shell.height * 0.02, shell.right - w * 0.02,
              shell.bottom - shell.height * 0.16),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.035
          ..color = _gold);
    // Baş (sağda), selam verirken hafif yana eğik
    final tilt = mood == MascotMood.wave ? math.sin(t * math.pi * 2) * 0.12 : 0.0;
    final head = Offset(w * 0.8, s.height * 0.42);
    c.save();
    c.translate(head.dx, head.dy);
    c.rotate(tilt);
    final hr = w * 0.17;
    c.drawCircle(Offset.zero, hr, Paint()..color = _skin);
    c.drawCircle(Offset.zero, hr, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.02
      ..color = _skinDark);
    // Yanak
    c.drawCircle(Offset(hr * 0.1, hr * 0.35), hr * 0.18, Paint()..color = const Color(0x55FF8A80));
    // Gözler: kırpma ya da mutlu kapalı göz
    final blink = (t % 2.6) > 2.45;
    final eye = Offset(hr * 0.25, -hr * 0.15);
    if (mood == MascotMood.happy) {
      c.drawArc(Rect.fromCenter(center: eye, width: hr * 0.42, height: hr * 0.36), math.pi, math.pi, false, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..strokeCap = StrokeCap.round
        ..color = _ink);
    } else if (blink) {
      c.drawLine(eye - Offset(hr * 0.16, 0), eye + Offset(hr * 0.16, 0), Paint()
        ..strokeWidth = w * 0.02
        ..strokeCap = StrokeCap.round
        ..color = _ink);
    } else {
      c.drawCircle(eye, hr * 0.2, Paint()..color = _ink);
      c.drawCircle(eye + Offset(-hr * 0.06, -hr * 0.07), hr * 0.07, Paint()..color = Colors.white);
    }
    // Ağız: konuşurken açılıp kapanır
    final talking = mood == MascotMood.talk;
    final open = talking ? (math.sin(t * math.pi * 6)).abs() : 0.0;
    if (open > 0.15) {
      c.drawOval(Rect.fromCenter(center: Offset(hr * 0.45, hr * 0.32), width: hr * 0.3, height: hr * 0.12 + hr * 0.2 * open),
          Paint()..color = const Color(0xFF7A2E2E));
    } else {
      c.drawArc(Rect.fromCenter(center: Offset(hr * 0.42, hr * 0.22), width: hr * 0.4, height: hr * 0.3), 0.2, math.pi - 0.4, false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.018
            ..strokeCap = StrokeCap.round
            ..color = _ink);
    }
    c.restore();
    // El sallama: ön ayak havada
    if (mood == MascotMood.wave || mood == MascotMood.happy) {
      final a = -0.9 + math.sin(t * math.pi * 3) * 0.5;
      c.save();
      c.translate(w * 0.7, s.height * 0.62);
      c.rotate(a);
      c.drawOval(Rect.fromLTWH(0, -w * 0.05, w * 0.2, w * 0.1), leg);
      c.restore();
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_MascotPainter o) => o.t != t || o.mood != mood;
}

/// Yeşo'nun konuşma balonu ile birlikte göründüğü kart.
class MascotSays extends StatelessWidget {
  final String text;
  final double size;
  final MascotMood mood;
  final Widget? action;
  const MascotSays({super.key, required this.text, this.size = 110, this.mood = MascotMood.talk, this.action});

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Mascot(size: size, mood: mood),
      const SizedBox(width: 6),
      Flexible(
        child: Container(
          margin: EdgeInsets.only(bottom: size * 0.35),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBF0),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
              bottomRight: Radius.circular(20),
              bottomLeft: Radius.circular(4),
            ),
            border: Border.all(color: const Color(0xFFE2A93B), width: 1.5),
            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 14, offset: Offset(0, 6))],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(text, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Color(0xFF16233A), height: 1.35)),
            if (action != null) ...[const SizedBox(height: 10), action!],
          ]),
        ),
      ),
    ]);
  }
}
