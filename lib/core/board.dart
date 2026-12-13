import 'layout.dart';
import 'tile.dart';

typedef Move = (int, int);

/// Tahta durumu: her yuvanın yüzü ve masada olup olmadığı.
class Board {
  final Geometry geo;
  final List<int> faces;
  final List<bool> present;

  /// Yalnızca üstü kapalı taşları kilitle (Vita 5-taş yuva modu).
  bool topOnly = false;

  /// Buzlu taşlar: bir komşusu kalkana dek seçilemez.
  final Set<int> ice = {};

  /// Kilit ve anahtar: anahtar taşları kalkana dek kilitli taşlar seçilemez.
  final Set<int> keys = {};
  final Set<int> locks = {};

  bool get unlocked {
    for (final k in keys) {
      if (present[k]) return false;
    }
    return true;
  }

  bool isLocked(int i) => locks.contains(i) && !unlocked;
  int _remaining;

  Board(this.geo, List<int> faces)
      : faces = List.of(faces),
        present = List.filled(geo.size, true),
        _remaining = geo.size;

  Board._copy(this.geo, this.faces, this.present, this._remaining);

  Board copy() => Board._copy(geo, List.of(faces), List.of(present), _remaining)
    ..topOnly = topOnly
    ..ice.addAll(ice)
    ..keys.addAll(keys)
    ..locks.addAll(locks);

  /// Buzlu ve henüz hiçbir komşusu kalkmamış mı?
  bool isFrozen(int i) {
    if (!ice.contains(i)) return false;
    for (final j in geo.neighbors[i]) {
      if (!present[j]) return false;
    }
    return true;
  }

  int get size => geo.size;

  /// [present] doğrudan değiştirildikten sonra sayacı yeniden hesaplar.
  void resetRemaining() => _remaining = present.where((p) => p).length;
  int get remaining => _remaining;
  bool get isCleared => _remaining == 0;

  bool isCovered(int i) {
    for (final j in geo.coveredBy[i]) {
      if (present[j]) return true;
    }
    return false;
  }

  bool _sideBlocked(List<int> side) {
    for (final j in side) {
      if (present[j]) return true;
    }
    return false;
  }

  bool isFree(int i) {
    if (!present[i] || isCovered(i)) return false;
    if (ice.isNotEmpty && isFrozen(i)) return false;
    if (locks.isNotEmpty && isLocked(i)) return false;
    if (topOnly) return true;
    return !_sideBlocked(geo.left[i]) || !_sideBlocked(geo.right[i]);
  }

  /// Taşı kilitli tutan taşlar ("neden kilitli?" göstergesi için).
  /// Üstte taş varsa onlar; yoksa iki yandaki taşlar.
  List<int> blockersOf(int i) {
    if (!present[i]) return const [];
    final above = [for (final j in geo.coveredBy[i]) if (present[j]) j];
    if (above.isNotEmpty || topOnly) return above;
    final l = [for (final j in geo.left[i]) if (present[j]) j];
    final r = [for (final j in geo.right[i]) if (present[j]) j];
    if (l.isEmpty || r.isEmpty) return const [];
    return [...l, ...r];
  }

  List<int> freeSlots() => [for (var i = 0; i < size; i++) if (isFree(i)) i];

  bool canMatch(int a, int b) =>
      a != b && isFree(a) && isFree(b) && TileFace.matches(faces[a], faces[b]);

  /// Şu an yapılabilecek tüm eşleşmeler.
  List<Move> availableMoves() {
    final byGroup = <int, List<int>>{};
    for (final i in freeSlots()) {
      byGroup.putIfAbsent(TileFace.matchGroup(faces[i]), () => []).add(i);
    }
    final moves = <Move>[];
    for (final g in byGroup.values) {
      for (var a = 0; a < g.length; a++) {
        for (var b = a + 1; b < g.length; b++) {
          moves.add((g[a], g[b]));
        }
      }
    }
    return moves;
  }

  bool get hasMoves {
    final seen = <int>{};
    for (final i in freeSlots()) {
      if (!seen.add(TileFace.matchGroup(faces[i]))) return true;
    }
    return false;
  }

  void remove(int a, int b) {
    assert(present[a] && present[b]);
    present[a] = false;
    present[b] = false;
    _remaining -= 2;
  }

  void removeOne(int a) {
    assert(present[a]);
    present[a] = false;
    _remaining -= 1;
  }

  void restore(int a, int b) {
    assert(!present[a] && !present[b]);
    present[a] = true;
    present[b] = true;
    _remaining += 2;
  }

  void restoreOne(int a) {
    assert(!present[a]);
    present[a] = true;
    _remaining += 1;
  }

  List<int> presentSlots() => [for (var i = 0; i < size; i++) if (present[i]) i];
}
