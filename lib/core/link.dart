import 'rng.dart';
import 'tile.dart';

/// Bağla: tek katmanlı ızgara. Aynı iki taş, en fazla iki dönüş yapan ve boş
/// hücrelerden (ızgaranın dışı dahil) geçen bir çizgiyle bağlanabiliyorsa eşleşir.
class LinkGame {
  final int w, h;

  /// Dolgu dahil (w+2) x (h+2) hücre; -1 boş.
  final List<int> cells;

  LinkGame._(this.w, this.h, this.cells);

  int idx(int x, int y) => (y + 1) * (w + 2) + (x + 1);
  int faceAt(int x, int y) => cells[idx(x, y)];
  bool filled(int x, int y) => cells[idx(x, y)] >= 0;
  int get remaining => cells.where((c) => c >= 0).length;
  bool get won => remaining == 0;

  /// Çözülebilir üretim: dolu ızgaradan bağlanabilir çiftler çıkarılarak
  /// geriye doğru kurulur; her çifte aynı yüz verilir.
  factory LinkGame.generate(int w, int h, int seed, {int distinct = 16}) {
    final rng = Rng(seed);
    final total = (w + 2) * (h + 2);
    for (var attempt = 0; attempt < 40; attempt++) {
      final occ = List.filled(total, -1);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          occ[(y + 1) * (w + 2) + (x + 1)] = 0;
        }
      }
      final g = LinkGame._(w, h, occ);
      final pairs = <(int, int)>[];
      var ok = true;
      while (g.remaining > 0) {
        final cellsLeft = [for (var i = 0; i < total; i++) if (occ[i] >= 0) i];
        rng.shuffle(cellsLeft);
        (int, int)? found;
        for (final a in cellsLeft) {
          final targets = g._reach(a, anyFace: true).keys.toList();
          if (targets.isNotEmpty) {
            found = (a, targets[rng.nextInt(targets.length)]);
            break;
          }
        }
        if (found == null) {
          ok = false;
          break;
        }
        occ[found.$1] = -1;
        occ[found.$2] = -1;
        pairs.add(found);
      }
      if (!ok) continue;
      final pool = List.generate(TileFace.count, (f) => f);
      rng.shuffle(pool);
      final d = distinct.clamp(4, TileFace.count);
      for (var k = 0; k < pairs.length; k++) {
        final f = pool[(k ~/ 2) % d];
        occ[pairs[k].$1] = f;
        occ[pairs[k].$2] = f;
      }
      return g;
    }
    throw StateError('Bağla tahtası üretilemedi');
  }

  static const _dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)];

  /// [from] hücresinden ≤2 dönüşle ulaşılabilen dolu hücreler ve yolları.
  Map<int, List<int>> _reach(int from, {bool anyFace = false}) {
    final W = w + 2, H = h + 2;
    final face = cells[from];
    final out = <int, List<int>>{};
    // Her yönde, dönüş sayısı ve yol ile genişlik öncelikli arama
    final best = <int, int>{}; // (hücre*4+yön) → en az dönüş
    final queue = <(int, int, int, List<int>)>[]; // hücre, yön, dönüş, yol
    for (var d = 0; d < 4; d++) {
      queue.add((from, d, 0, [from]));
    }
    var head = 0;
    while (head < queue.length) {
      final (cell, dir, turns, path) = queue[head++];
      final x = cell % W, y = cell ~/ W;
      final (dx, dy) = _dirs[dir];
      final nx = x + dx, ny = y + dy;
      if (nx < 0 || ny < 0 || nx >= W || ny >= H) continue;
      final next = ny * W + nx;
      if (cells[next] >= 0) {
        if (next != from && (anyFace || cells[next] == face) && !out.containsKey(next)) {
          out[next] = [...path, next];
        }
        continue;
      }
      for (var nd = 0; nd < 4; nd++) {
        final nt = turns + (nd == dir ? 0 : 1);
        if (nt > 2) continue;
        if (_dirs[nd].$1 == -dx && _dirs[nd].$2 == -dy) continue;
        final key = next * 4 + nd;
        if ((best[key] ?? 99) <= nt) continue;
        best[key] = nt;
        queue.add((next, nd, nt, nd == dir ? [...path.sublist(0, path.length - (path.length > 1 && turns == nt ? 1 : 0)), next] : [...path, next]));
      }
    }
    return out;
  }

  /// İki hücre (dolgusuz koordinat) bağlanabilir mi; bağlanırsa köşe noktaları.
  List<(int, int)>? connect(int ax, int ay, int bx, int by) {
    final a = idx(ax, ay), b = idx(bx, by);
    if (a == b || cells[a] < 0 || cells[a] != cells[b]) return null;
    final path = _reach(a)[b];
    if (path == null) return null;
    final W = w + 2;
    return [for (final c in path) (c % W - 1, c ~/ W - 1)];
  }

  void remove(int ax, int ay, int bx, int by) {
    cells[idx(ax, ay)] = -1;
    cells[idx(bx, by)] = -1;
  }

  void restore(int ax, int ay, int bx, int by, int face) {
    cells[idx(ax, ay)] = face;
    cells[idx(bx, by)] = face;
  }

  /// Şu an yapılabilen bir hamle (ipucu); yoksa null.
  ((int, int), (int, int))? findMove() {
    final W = w + 2;
    for (var i = 0; i < cells.length; i++) {
      if (cells[i] < 0) continue;
      final r = _reach(i);
      if (r.isNotEmpty) {
        final j = r.keys.first;
        return ((i % W - 1, i ~/ W - 1), (j % W - 1, j ~/ W - 1));
      }
    }
    return null;
  }

  /// Kalan taşları karıştır (çıkmazda).
  void shuffle(Rng rng) {
    final idxs = [for (var i = 0; i < cells.length; i++) if (cells[i] >= 0) i];
    final fs = [for (final i in idxs) cells[i]];
    rng.shuffle(fs);
    for (var k = 0; k < idxs.length; k++) {
      cells[idxs[k]] = fs[k];
    }
  }
}
