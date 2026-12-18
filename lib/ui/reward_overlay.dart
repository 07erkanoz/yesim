import 'package:flutter/services.dart';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../state/powers.dart';
import '../state/progress.dart';
import 'album_art.dart';
import 'album_screen.dart';
import 'mascot.dart';
import 'widgets.dart';

/// Bölüm sonu kutlaması: yıldızlar sırayla dolar, yeşim sayarak artar,
/// sandık sallanıp açılır, yeni açılan özellikler kart kart belirir.
class RewardOverlay extends StatefulWidget {
  final LevelReward? reward;
  final int stars;
  final double seconds;
  final int hints;
  final String title;
  final Color accent;
  final VoidCallback onNext, onReplay, onMenu;
  final String nextLabel;
  final List<String> extras;

  /// Serbest Oyun tahta kodu: dokununca panoya kopyalanır.
  final String? code;

  const RewardOverlay({
    super.key,
    required this.reward,
    required this.stars,
    required this.seconds,
    required this.hints,
    required this.title,
    required this.accent,
    required this.onNext,
    required this.onReplay,
    required this.onMenu,
    required this.nextLabel,
    this.extras = const [],
    this.code,
  });

  @override
  State<RewardOverlay> createState() => _RewardOverlayState();
}

class _RewardOverlayState extends State<RewardOverlay> with TickerProviderStateMixin {
  late final AnimationController _a =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))..forward();
  late final AnimationController _rays =
      AnimationController(vsync: this, duration: const Duration(seconds: 20))..repeat();

  @override
  void dispose() {
    _a.dispose();
    _rays.dispose();
    super.dispose();
  }

  double _seg(double from, double to) => ((_a.value - from) / (to - from)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final r = widget.reward;
    final t = widget.seconds.floor();
    return AnimatedBuilder(
      animation: Listenable.merge([_a, _rays]),
      builder: (context, _) {
        final bg = _seg(0, 0.1);
        return Container(
          color: Colors.black.withValues(alpha: 0.55 * bg),
          alignment: Alignment.center,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Stack(alignment: Alignment.topCenter, clipBehavior: Clip.none, children: [
              // Dönen ışık huzmeleri
              Positioned(
                top: -60,
                child: Opacity(
                  opacity: 0.55 * _seg(0.05, 0.25),
                  child: Transform.rotate(
                    angle: _rays.value * math.pi * 2,
                    child: CustomPaint(size: const Size(420, 420), painter: _RaysPainter(widget.accent)),
                  ),
                ),
              ),
              Positioned(
                top: -10,
                left: -6,
                child: Opacity(
                  opacity: _seg(0.1, 0.2),
                  child: Transform.translate(
                    offset: Offset(0, (1 - Curves.easeOutBack.transform(_seg(0.1, 0.25))) * 40),
                    child: const Mascot(size: 96, mood: MascotMood.happy),
                  ),
                ),
              ),
              Transform.scale(
                scale: 0.6 + 0.4 * Curves.easeOutBack.transform(_seg(0, 0.14)),
                child: Opacity(
                  opacity: _seg(0, 0.1),
                  child: Container(
                    margin: const EdgeInsets.only(top: 40),
                    constraints: const BoxConstraints(maxWidth: 400),
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBF0),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: const Color(0xFFE2A93B), width: 2),
                      boxShadow: const [BoxShadow(blurRadius: 50, color: Colors.black54, offset: Offset(0, 20))],
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(widget.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: Color(0xFF0E4A3B))),
                      const SizedBox(height: 12),
                      _stars(),
                      const SizedBox(height: 10),
                      Text('Süre ${t ~/ 60}:${(t % 60).toString().padLeft(2, '0')}  ·  İpucu ${widget.hints}',
                          style: const TextStyle(fontSize: 14, color: Colors.black54, fontWeight: FontWeight.w600)),
                      for (var i = 0; i < widget.extras.length; i++)
                        Opacity(
                          opacity: _seg(0.3 + i * 0.04, 0.36 + i * 0.04),
                          child: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(widget.extras[i],
                                style: const TextStyle(color: Color(0xFFB8862E), fontWeight: FontWeight.w800)),
                          ),
                        ),
                      if (widget.code != null) ...[
                        const SizedBox(height: 10),
                        _CodeChip(code: widget.code!),
                      ],
                      if (r != null) ...[
                        const SizedBox(height: 16),
                        _jadeRow(r),
                        if (r.chest) ...[const SizedBox(height: 14), _chest(r)],
                        if (r.powers.isNotEmpty) ...[const SizedBox(height: 12), _powers(r)],
                        if (r.chapterClear) ...[const SizedBox(height: 12), _trophy()],
                        if (r.pieces.isNotEmpty) ...[const SizedBox(height: 12), _pieces(r)],
                        for (var i = 0; i < r.newUnlocks.length; i++) ...[
                          const SizedBox(height: 10),
                          _unlockCard(r.newUnlocks[i], 0.62 + i * 0.08),
                        ],
                      ],
                      const SizedBox(height: 20),
                      Opacity(
                        opacity: _seg(0.55, 0.7),
                        child: Column(children: [
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                backgroundColor: const Color(0xFF1C7560),
                                textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                              ),
                              onPressed: widget.onNext,
                              icon: const Icon(Icons.play_arrow_rounded),
                              label: Text(widget.nextLabel),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                            TextButton.icon(
                                onPressed: widget.onReplay,
                                icon: const Icon(Icons.replay_rounded),
                                label: const Text('Tekrar')),
                            TextButton.icon(
                                onPressed: widget.onMenu, icon: const Icon(Icons.map_rounded), label: const Text('Harita')),
                          ]),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _stars() {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < 3; i++)
        Builder(builder: (_) {
          final s = _seg(0.12 + i * 0.08, 0.24 + i * 0.08);
          final on = i < widget.stars;
          final e = on ? Curves.elasticOut.transform(s) : s;
          return Transform.translate(
            offset: Offset(0, i == 1 ? -10 : 0),
            child: Transform.rotate(
              angle: (1 - s) * (i - 1) * 0.8,
              child: Transform.scale(
                scale: on ? e * (i == 1 ? 1.2 : 1) : 0.9,
                child: Icon(Icons.star_rounded,
                    size: 62,
                    color: on ? const Color(0xFFFFB300) : Colors.black12,
                    shadows: on ? const [Shadow(color: Color(0xAAFF8F00), blurRadius: 16)] : null),
              ),
            ),
          );
        }),
    ]);
  }

  Widget _jadeRow(LevelReward r) {
    final s = _seg(0.36, 0.56);
    final shown = (r.jade * Curves.easeOutCubic.transform(s)).round();
    return Opacity(
      opacity: _seg(0.34, 0.4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFE6F5EF),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Transform.rotate(angle: math.sin(s * math.pi * 4) * 0.2 * (1 - s), child: const JadeGem(size: 30)),
          const SizedBox(width: 10),
          Text('+$shown',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFF0E4A3B))),
          const SizedBox(width: 6),
          const Text('yeşim', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1C7560))),
        ]),
      ),
    );
  }

  Widget _powers(LevelReward r) {
    final entries = r.powers.entries.toList();
    return Wrap(alignment: WrapAlignment.center, spacing: 10, runSpacing: 8, children: [
      for (var i = 0; i < entries.length; i++)
        Builder(builder: (_) {
          final s = _seg(0.56 + i * 0.05, 0.66 + i * 0.05);
          final d = powerById(entries[i].key);
          return Transform.scale(
            scale: Curves.elasticOut.transform(s),
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
              decoration: BoxDecoration(
                color: d.color.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: d.color, width: 1.5),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                CircleAvatar(radius: 14, backgroundColor: d.color, child: Icon(d.icon, color: Colors.white, size: 18)),
                const SizedBox(width: 6),
                Text('+${entries[i].value} ${d.name}',
                    style: TextStyle(fontWeight: FontWeight.w900, color: Color.lerp(d.color, Colors.black, 0.45))),
              ]),
            ),
          );
        }),
    ]);
  }

  Widget _pieces(LevelReward r) {
    final s = _seg(0.58, 0.7);
    return Column(children: [
      Opacity(
        opacity: s,
        child: Text(r.pagesDone.isNotEmpty ? 'Çini sayfası tamamlandı: ${albumPages[r.pagesDone.first].name}! +150 yeşim'
            : 'Yeni çini parçası!',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF8A6214))),
      ),
      const SizedBox(height: 6),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < r.pieces.length; i++)
          Builder(builder: (_) {
            final t = _seg(0.6 + i * 0.05, 0.75 + i * 0.05);
            return Transform.translate(
              offset: Offset(0, (1 - Curves.easeOutBack.transform(t)) * 60),
              child: Transform.rotate(
                angle: (1 - t) * 0.8,
                child: Opacity(
                  opacity: t,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: AlbumPiece(page: r.pieces[i].$1, index: r.pieces[i].$2, size: 64),
                  ),
                ),
              ),
            );
          }),
      ]),
    ]);
  }

  Widget _trophy() {
    final s = _seg(0.5, 0.65);
    return Transform.scale(
      scale: Curves.elasticOut.transform(s),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2010),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFFFD98A), width: 2),
        ),
        child: const Row(children: [
          Icon(Icons.emoji_events_rounded, color: Color(0xFFFFC94A), size: 48),
          SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Durak tamamlandı!', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
              Text('Kupa, +100 yeşim ve her güçten bir tane', style: TextStyle(color: Colors.white70, fontSize: 13)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _chest(LevelReward r) {
    final shake = _seg(0.42, 0.52);
    final open = _seg(0.52, 0.6);
    return Column(children: [
      SizedBox(
        height: 92,
        child: Stack(alignment: Alignment.center, children: [
          if (open > 0)
            Transform.scale(
              scale: 0.5 + open * 1.2,
              child: Opacity(
                opacity: (1 - open) * 0.9 + 0.1,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [Color(0xFFFFE082), Color(0x00FFE082)]),
                  ),
                ),
              ),
            ),
          Transform.rotate(
            angle: math.sin(shake * math.pi * 10) * 0.12 * (1 - open),
            child: Transform.scale(
              scale: 1 + 0.15 * math.sin(open * math.pi),
              child: Icon(open > 0.3 ? Icons.redeem_rounded : Icons.card_giftcard_rounded,
                  size: 66, color: const Color(0xFFB8862E)),
            ),
          ),
        ]),
      ),
      Opacity(
        opacity: open,
        child: Text('Sandık: +${r.hints} ipucu, +${r.shuffles} karıştırma, +40 yeşim',
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF8A6214))),
      ),
    ]);
  }

  Widget _unlockCard(dynamic u, double at) {
    final s = _seg(at, at + 0.1);
    return Opacity(
      opacity: s,
      child: Transform.translate(
        offset: Offset(0, (1 - Curves.easeOutBack.transform(s)) * 30),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Color.lerp(widget.accent, Colors.black, 0.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(children: [
            const Icon(Icons.lock_open_rounded, color: Colors.white, size: 30),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Yeni: ${u.title}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16)),
                Text(u.description as String, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _RaysPainter extends CustomPainter {
  final Color color;
  _RaysPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final p = Paint()..color = color.withValues(alpha: 0.35);
    for (var k = 0; k < 12; k++) {
      final a = k * math.pi / 6;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a - 0.1) * size.width / 2, c.dy + math.sin(a - 0.1) * size.height / 2)
        ..lineTo(c.dx + math.cos(a + 0.1) * size.width / 2, c.dy + math.sin(a + 0.1) * size.height / 2)
        ..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_RaysPainter old) => false;
}

/// Tahta kodu rozeti: mürekkep zemin, altın yazı; dokununca kopyalar.
class _CodeChip extends StatefulWidget {
  final String code;
  const _CodeChip({required this.code});
  @override
  State<_CodeChip> createState() => _CodeChipState();
}

class _CodeChipState extends State<_CodeChip> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: widget.code));
          if (mounted) setState(() => _copied = true);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF16233A),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2A93B)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Text('Tahta kodu  ', style: TextStyle(color: Color(0xFFFFFBF0), fontSize: 13, fontWeight: FontWeight.w700)),
            Text(widget.code,
                style: const TextStyle(
                    color: Color(0xFFFFD98A), fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
            const SizedBox(width: 8),
            Icon(_copied ? Icons.check_rounded : Icons.copy_rounded, size: 16, color: const Color(0xFFFFD98A)),
          ]),
        ),
      ),
    );
  }
}
