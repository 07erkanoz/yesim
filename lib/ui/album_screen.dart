import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../state/progress.dart';
import 'album_art.dart';
import 'widgets.dart';

/// Tek bir çini parçasını (3x3 ızgarada [index]) çizer.
class AlbumPiece extends StatelessWidget {
  final int page, index;
  final double size;
  const AlbumPiece({super.key, required this.page, required this.index, this.size = 60});

  @override
  Widget build(BuildContext context) => CustomPaint(size: Size.square(size), painter: _PiecePainter(page, index));
}

class _PiecePainter extends CustomPainter {
  final int page, index;
  _PiecePainter(this.page, this.index);

  @override
  void paint(Canvas c, Size s) {
    final full = s.width * 3;
    c.save();
    c.clipRRect(RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.width * 0.08)));
    c.translate(-(index % 3) * s.width, -(index ~/ 3) * s.width);
    paintAlbumArt(c, Size.square(full), page);
    c.restore();
    c.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, Radius.circular(s.width * 0.08)), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xFFD4A03A));
  }

  @override
  bool shouldRepaint(_PiecePainter o) => o.page != page || o.index != index;
}

class AlbumScreen extends StatefulWidget {
  const AlbumScreen({super.key});

  @override
  State<AlbumScreen> createState() => _AlbumScreenState();
}

class _AlbumScreenState extends State<AlbumScreen> {
  final _pc = PageController(viewportFraction: 0.86);
  double _page = 0;
  Progress get p => Progress.instance;

  @override
  void initState() {
    super.initState();
    _pc.addListener(() => setState(() => _page = _pc.page ?? 0));
  }

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = [for (var i = 0; i < albumPages.length; i++) p.piecesOn(i)].fold<int>(0, (a, b) => a + b);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(child: Backdrop.scene(p.currentLevel, animate: !p.powerSave)),
        SafeArea(
          child: Column(children: [
            Row(children: [
              IconButton(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white)),
              const Text('Çini Albümü', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900)),
              const Spacer(),
              Text('$total / ${albumPages.length * 9}',
                  style: const TextStyle(color: Color(0xFFFFD98A), fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(width: 16),
            ]),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 4),
              child: Text('Bölümlerden ve sandıklardan çini parçaları düşer. Bir sayfayı tamamla, büyük ödülü al!',
                  textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 13)),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: albumPages.length,
                itemBuilder: (_, i) {
                  // Sayfa çevirme: kenara gittikçe döner ve küçülür
                  final d = (i - _page).clamp(-1.0, 1.0);
                  return Transform(
                    alignment: d > 0 ? Alignment.centerLeft : Alignment.centerRight,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0015)
                      ..rotateY(-d * 0.6),
                    child: Opacity(opacity: 1 - d.abs() * 0.4, child: _pageCard(i)),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
          ]),
        ),
      ]),
    );
  }

  Widget _pageCard(int page) {
    final have = p.piecesOn(page);
    final done = have == 9;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF5EBD3),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: done ? const Color(0xFFD4A03A) : const Color(0xFFB8A27A), width: done ? 4 : 2),
          boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 20, offset: Offset(0, 10))],
        ),
        child: Column(children: [
          Text(albumPages[page].name,
              style: const TextStyle(fontFamily: 'Fraunces', fontSize: 24, fontWeight: FontWeight.w900, color: Color(0xFF16233A))),
          Text(albumPages[page].subtitle, style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Expanded(
            child: LayoutBuilder(builder: (_, cons) {
              final side = math.min(cons.maxWidth, cons.maxHeight);
              final cell = side / 3;
              return Center(
                child: SizedBox(
                  width: side,
                  height: side,
                  child: Stack(children: [
                    for (var i = 0; i < 9; i++)
                      Positioned(
                        left: (i % 3) * cell,
                        top: (i ~/ 3) * cell,
                        child: p.hasPiece(page, i)
                            ? AlbumPiece(page: page, index: i, size: cell)
                            : Container(
                                width: cell,
                                height: cell,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE2D5B6),
                                  borderRadius: BorderRadius.circular(cell * 0.08),
                                  border: Border.all(color: const Color(0xFFC9B68C), width: 1.5),
                                ),
                                alignment: Alignment.center,
                                child: Icon(Icons.question_mark_rounded, color: const Color(0xFFB8A27A), size: cell * 0.35),
                              ),
                      ),
                  ]),
                ),
              );
            }),
          ),
          const SizedBox(height: 10),
          done
              ? const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.verified_rounded, color: Color(0xFFD4A03A)),
                  SizedBox(width: 6),
                  Text('Tamamlandı', style: TextStyle(fontWeight: FontWeight.w900, color: Color(0xFF8A6214), fontSize: 16)),
                ])
              : Column(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                        value: have / 9, minHeight: 8, color: const Color(0xFF1F7A63), backgroundColor: const Color(0xFFE2D5B6)),
                  ),
                  const SizedBox(height: 4),
                  Text('$have / 9 parça · ödül: 150 yeşim + güçler',
                      style: const TextStyle(color: Colors.black54, fontWeight: FontWeight.w700, fontSize: 13)),
                ]),
        ]),
      ),
    );
  }
}
