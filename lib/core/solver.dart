import 'board.dart';
import 'rng.dart';
import 'tile.dart';

enum Solvability { solvable, unsolvable, unknown }

class SolveResult {
  final Solvability status;

  /// Çözülebilirse baştan sona hamleler.
  final List<Move> moves;
  final int nodes;
  const SolveResult(this.status, this.moves, this.nodes);
}

/// Derinlik öncelikli çözücü: Zobrist özetleriyle ölü durumları hatırlar,
/// güvenli hamleleri (grubun kalan tüm taşları serbestse) zorunlu alır.
class Solver {
  final Board _b;
  final int maxNodes;
  final List<int> _zobrist;
  final List<bool> _start;
  final Set<int> _dead = {};
  int _nodes = 0;
  int _budget = 0;
  int _restart = 0;
  final Rng _rng = Rng(0x5EED);

  /// İlk turda saf sezgisel sıra, sonraki turlarda rastgele sarsıntı.
  int _jitter() => _restart == 0 ? 0 : _rng.nextInt(40);
  final List<Move> _path = [];

  /// above[i]: i'nin (dolaylı) üstündeki yuvalar.
  final List<Set<int>> _above;

  Solver(Board board, {this.maxNodes = 200000})
      : _b = board.copy(),
        _start = List.of(board.present),
        _zobrist = _makeZobrist(board.size),
        _above = _aboveClosure(board);

  static final Expando<List<Set<int>>> _aboveCache = Expando();

  static List<Set<int>> _aboveClosure(Board b) {
    final cached = _aboveCache[b.geo];
    if (cached != null) return cached;
    final g = b.geo;
    final out = List<Set<int>?>.filled(g.size, null);
    Set<int> calc(int i) {
      final c = out[i];
      if (c != null) return c;
      final s = <int>{};
      for (final j in g.coveredBy[i]) {
        s.add(j);
        s.addAll(calc(j));
      }
      return out[i] = s;
    }
    for (var i = 0; i < g.size; i++) {
      calc(i);
    }
    final res = out.cast<Set<int>>();
    _aboveCache[b.geo] = res;
    return res;
  }

  static List<int> _makeZobrist(int n) {
    final r = Rng(0xC0FFEE);
    return List.generate(n, (_) => (r.nextU32() << 32) ^ r.nextU32());
  }

  static SolveResult solve(Board board, {int maxNodes = 200000}) =>
      Solver(board, maxNodes: maxNodes)._run();

  SolveResult _run() {
    var hash = 0;
    for (var i = 0; i < _b.size; i++) {
      if (_b.present[i]) hash ^= _zobrist[i];
    }
    // Ağır kuyruklu aramalar için artan bütçeli yeniden başlatmalar.
    // Ölü durum belleği turlar arasında geçerli kalır.
    var per = 4000;
    while (true) {
      _budget = _nodes + per;
      if (_budget > maxNodes) _budget = maxNodes;
      _path.clear();
      _b.present.setAll(0, _start);
      _b.resetRemaining();
      if (_dfs(hash)) {
        return SolveResult(Solvability.solvable, List.of(_path), _nodes);
      }
      if (_nodes <= _budget) {
        return SolveResult(Solvability.unsolvable, const [], _nodes);
      }
      if (_budget >= maxNodes) {
        return SolveResult(Solvability.unknown, const [], _nodes);
      }
      _restart++;
      per = per * 3 ~/ 2;
    }
  }

  /// Kalan 2 taşlı gruplar zorunlu çiftlerdir. G çiftinin bir taşının üstünde
  /// H çiftinin taşı varsa H, G'den önce kalkmalıdır. Bu ilişkide döngü varsa
  /// hiçbir sıra işe yaramaz.
  bool _forcedCycle(Map<int, List<int>> members) {
    final forced = <int>[];
    final groupOf = <int, int>{};
    for (final e in members.entries) {
      if (e.value.length == 2) {
        groupOf[e.value[0]] = forced.length;
        groupOf[e.value[1]] = forced.length;
        forced.add(e.key);
      }
    }
    if (forced.length < 2) return false;
    final n = forced.length;
    final adj = List.generate(n, (_) => <int>{});
    groupOf.forEach((tile, g) {
      for (final up in _above[tile]) {
        if (!_b.present[up]) continue;
        final h = groupOf[up];
        if (h != null && h != g) adj[g].add(h);
      }
    });
    final state = List.filled(n, 0); // 0 yeni, 1 yolda, 2 bitti
    bool visit(int v) {
      state[v] = 1;
      for (final w in adj[v]) {
        if (state[w] == 1) return true;
        if (state[w] == 0 && visit(w)) return true;
      }
      state[v] = 2;
      return false;
    }
    for (var v = 0; v < n; v++) {
      if (state[v] == 0 && visit(v)) return true;
    }
    return false;
  }

  bool _compatible(int a, int b) =>
      !_above[a].contains(b) && !_above[b].contains(a);

  /// Bir taşın kaldırılmasıyla açılabilecek taş sayısı (sıralama için).
  int _weight(int i) {
    var w = 0;
    final g = _b.geo;
    for (final j in g.covers[i]) {
      if (_b.present[j]) w += 3;
    }
    for (final j in g.left[i]) {
      if (_b.present[j]) w++;
    }
    for (final j in g.right[i]) {
      if (_b.present[j]) w++;
    }
    return w + g.layout.slots[i].z * 2;
  }

  List<Move> _candidates() {
    final free = <int, List<int>>{};
    final total = <int, int>{};
    for (var i = 0; i < _b.size; i++) {
      if (!_b.present[i]) continue;
      final g = TileFace.matchGroup(_b.faces[i]);
      total[g] = (total[g] ?? 0) + 1;
      if (_b.isFree(i)) free.putIfAbsent(g, () => []).add(i);
    }
    // Budama: bir grubun kalan son iki taşından biri diğerinin üstündeyse
    // (ikisi aynı anda serbest olamaz) durum çözülemez.
    final members = <int, List<int>>{};
    for (var i = 0; i < _b.size; i++) {
      if (!_b.present[i]) continue;
      members.putIfAbsent(TileFace.matchGroup(_b.faces[i]), () => []).add(i);
    }
    for (final m in members.values) {
      if (m.length == 2) {
        if (!_compatible(m[0], m[1])) return const [];
      } else if (m.length == 4) {
        // Üç olası eşleştirmeden en az biri uyumlu olmalı.
        if (!((_compatible(m[0], m[1]) && _compatible(m[2], m[3])) ||
            (_compatible(m[0], m[2]) && _compatible(m[1], m[3])) ||
            (_compatible(m[0], m[3]) && _compatible(m[1], m[2])))) {
          return const [];
        }
      }
    }
    if (_forcedCycle(members)) return const [];
    final moves = <(Move, int)>[];
    for (final e in free.entries) {
      final f = e.value;
      if (f.length < 2) continue;
      if (f.length == total[e.key] && f.length.isEven) {
        // Güvenli: grubun kalanı tamamen serbest, sıra fark etmez.
        return [(f[0], f[1])];
      }
      for (var a = 0; a < f.length; a++) {
        for (var b = a + 1; b < f.length; b++) {
          moves.add(((f[a], f[b]),
              (_weight(f[a]) + _weight(f[b])) * 4 + _jitter()));
        }
      }
    }
    moves.sort((x, y) => y.$2.compareTo(x.$2));
    return [for (final m in moves) m.$1];
  }

  bool _dfs(int hash) {
    if (_b.remaining == 0) return true;
    if (++_nodes > _budget) return false;
    if (_dead.contains(hash)) return false;
    for (final (a, c) in _candidates()) {
      _b.remove(a, c);
      _path.add((a, c));
      if (_dfs(hash ^ _zobrist[a] ^ _zobrist[c])) return true;
      _path.removeLast();
      _b.restore(a, c);
      if (_nodes > _budget) return false;
    }
    _dead.add(hash);
    return false;
  }
}
