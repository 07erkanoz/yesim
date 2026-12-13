import 'board.dart';
import 'layout.dart';
import 'rng.dart';
import 'tile.dart';

/// Çözülebilir tahta üretici (ters inşa).
///
/// Dolu tahtadan başlayıp rastgele serbest çiftler kaldırılır; bu kaldırma
/// sırası geçerli bir çözümdür. Sonra her kaldırılan çifte eşleşen bir yüz
/// çifti atanır. Çıkmaza girilirse geri izlenir.
class Generator {
  final Geometry geo;
  final Rng rng;
  final int maxNodes;

  /// Son başarılı [assign] çağrısının kaldırma sırası (geçerli bir çözüm).
  List<(int, int)> lastSolution = const [];

  Generator(this.geo, this.rng, {this.maxNodes = 20000});

  /// Tam yeni tahta. Dizilim 144'ten küçükse yüz grupları rastgele seçilir.
  /// [distinctGroups] verilirse yalnızca o kadar farklı yüz grubu kullanılır
  /// (az çeşit = daha çok eşleşme seçeneği = daha kolay).
  /// [difficulty] (0.0 kolay .. 1.0 zor) verilirse başlangıçtaki açık eşleşme
  /// bolluğu ve katman derinliği bu eğriye göre dengelenir.
  Board newBoard({int? distinctGroups, double? difficulty}) {
    for (var attempt = 0; attempt < 50; attempt++) {
      final pairs = _pickPairs(geo.size ~/ 2, distinctGroups);
      final faces = assign(
        List.generate(geo.size, (i) => i),
        pairs,
        difficulty: difficulty,
      );
      if (faces != null) return Board(geo, faces);
    }
    throw StateError('Dizilim ${geo.layout.id} için tahta üretilemedi');
  }

  List<(int, int)> _pickPairs(int count, [int? distinct]) {
    var quads = TileFace.fullSetQuads();
    rng.shuffle(quads);
    if (distinct != null && distinct < quads.length) {
      quads = quads.sublist(0, distinct.clamp(1, quads.length));
    }
    final pairs = <(int, int)>[];
    var qi = 0;
    while (pairs.length < count) {
      final q = quads[qi % quads.length];
      qi++;
      pairs.add(q[0]);
      if (pairs.length < count) pairs.add(q[1]);
    }
    return pairs;
  }

  /// Verilen yuvalara (geri kalanı boş sayılır) çözülebilir biçimde yüz atar.
  /// Başarısızsa null. Dönen liste tüm yuvalar içindir; atanmayanlar -1.
  List<int>? assign(List<int> slots, List<(int, int)> pairs, {double? difficulty}) {
    assert(slots.length == pairs.length * 2);
    final present = List.filled(geo.size, false);
    for (final s in slots) {
      present[s] = true;
    }
    final order = <(int, int)>[];
    var nodes = 0;

    bool isFree(int i) {
      for (final j in geo.coveredBy[i]) {
        if (present[j]) return false;
      }
      var l = false, r = false;
      for (final j in geo.left[i]) {
        if (present[j]) {
          l = true;
          break;
        }
      }
      if (!l) return true;
      for (final j in geo.right[i]) {
        if (present[j]) {
          r = true;
          break;
        }
      }
      return !r;
    }

    var remaining = slots.length;

    bool rec() {
      if (remaining == 0) return true;
      if (++nodes > maxNodes) return false;
      final free = [for (final s in slots) if (present[s] && isFree(s)) s];
      if (free.length < 2) return false;
      rng.shuffle(free);
      if (difficulty != null && free.length >= 4) {
        // Kolay bölümlerde üst katmanları ve çok taş açan kenarları öne çekerek
        // oyuncuya ferah bir başlangıç sun; zor bölümlerde alt kenarları önce
        // soyarak üst yığınları kilitli bırak.
        final easyBias = difficulty < 0.42;
        final hardBias = difficulty > 0.68;
        if (easyBias || hardBias) {
          int weight(int i) => geo.layout.slots[i].z * 3 + geo.covers[i].length * 2;
          final window = free.length < 8 ? free.length : 8;
          final head = free.sublist(0, window)
            ..sort((a, b) => easyBias
                ? weight(b).compareTo(weight(a))
                : weight(a).compareTo(weight(b)));
          free.setRange(0, window, head);
        }
      }
      // Birkaç farklı çift dene.
      final tries = free.length < 4 ? 1 : 3;
      for (var t = 0; t < tries; t++) {
        final a = free[(t * 2) % free.length];
        final b = free[(t * 2 + 1) % free.length];
        if (a == b) continue;
        present[a] = false;
        present[b] = false;
        remaining -= 2;
        order.add((a, b));
        if (rec()) return true;
        order.removeLast();
        present[a] = true;
        present[b] = true;
        remaining += 2;
        if (nodes > maxNodes) return false;
      }
      return false;
    }

    if (!rec()) return null;
    lastSolution = List.unmodifiable(order);
    final shuffled = List.of(pairs);
    rng.shuffle(shuffled);
    if (difficulty != null && shuffled.length >= 6) {
      if (difficulty < 0.45) {
        // Kolay/erken bölümler: aynı gruptan ikinci çifti başlangıç adımlarına
        // yaklaştır ki ilk bakışta 6–10 açık eşleşme seçeneği bulunsun.
        final limit = shuffled.length < 10 ? shuffled.length : 10;
        for (var i = 0; i + 2 < limit; i += 2) {
          final g = TileFace.matchGroup(shuffled[i].$1);
          for (var j = limit; j < shuffled.length; j++) {
            if (TileFace.matchGroup(shuffled[j].$1) == g) {
              final tmp = shuffled[i + 1];
              shuffled[i + 1] = shuffled[j];
              shuffled[j] = tmp;
              break;
            }
          }
        }
      } else if (difficulty > 0.65) {
        // Zor bölümler: aynı yüz grubunun iki çiftini çözüm sırası boyunca
        // birbirinden uzak tutarak şans eseri erken çapraz eşleşmeleri azalt.
        final minGap = shuffled.length ~/ 3;
        for (var i = 0; i < shuffled.length - 1; i++) {
          final g = TileFace.matchGroup(shuffled[i].$1);
          if (TileFace.matchGroup(shuffled[i + 1].$1) == g) {
            final swapIdx = (i + 1 + minGap) % shuffled.length;
            final tmp = shuffled[i + 1];
            shuffled[i + 1] = shuffled[swapIdx];
            shuffled[swapIdx] = tmp;
          }
        }
      }
    }
    final faces = List.filled(geo.size, -1);
    for (var k = 0; k < order.length; k++) {
      final (a, b) = order[k];
      final (fa, fb) = shuffled[k];
      if (rng.nextInt(2) == 0) {
        faces[a] = fa;
        faces[b] = fb;
      } else {
        faces[a] = fb;
        faces[b] = fa;
      }
    }
    return faces;
  }

  /// Kalan taşları çözülebilir biçimde yeniden dağıtır. Yeni yüz listesi döner.
  List<int>? reshuffle(Board board) {
    final slots = board.presentSlots();
    final byGroup = <int, List<int>>{};
    for (final s in slots) {
      byGroup.putIfAbsent(TileFace.matchGroup(board.faces[s]), () => [])
          .add(board.faces[s]);
    }
    final pairs = <(int, int)>[];
    for (final g in byGroup.values) {
      for (var k = 0; k + 1 < g.length; k += 2) {
        pairs.add((g[k], g[k + 1]));
      }
    }
    for (var attempt = 0; attempt < 30; attempt++) {
      final f = assign(slots, pairs);
      if (f != null) {
        final out = List.of(board.faces);
        for (final s in slots) {
          out[s] = f[s];
        }
        return out;
      }
    }
    return null;
  }
}
