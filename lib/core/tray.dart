import 'layout.dart';
import 'rng.dart';
import 'tile.dart';

/// 3'lü Tepsi: üstü açık bir taşa dokununca tepsiye iner; tepside aynı üç
/// taş biriktiğinde patlar. Tepsi 7 gözdür; dolarsa oyun biter.
class TrayGame {
  static const traySize = 7;
  final Layout layout;
  final Geometry geo;
  final List<int> faces;
  final List<bool> present;

  /// Tepsideki taşlar (kaynak yuva numaraları), aynı yüzler yan yana.
  final List<int> tray = [];
  final List<(int, List<int>)> _undo = []; // (alınan yuva, o hamlede patlayan üçlü)

  /// Üretimdeki kazanan sıra (ipucunun son çaresi).
  List<int> plan = const [];

  TrayGame._(this.layout, this.geo, this.faces) : present = List.filled(faces.length, true);

  /// Çözülebilir üretim: rastgele bir "üstü açık taş" sırası çıkarılır ve
  /// ardışık üçlülere aynı yüz verilir; o sıra kazanan bir oyundur.
  factory TrayGame.generate(Layout layout, int seed, {int distinct = 12}) {
    final geo = Geometry(layout);
    final rng = Rng(seed);
    final n = layout.size - layout.size % 3;
    final alive = List.filled(layout.size, true);
    // Fazla taşlar (3'e tam bölünmüyorsa) en üstten atılır.
    final byTop = List.generate(layout.size, (i) => i)..sort((a, b) => layout.slots[b].z.compareTo(layout.slots[a].z));
    for (var k = 0; k < layout.size - n; k++) {
      alive[byTop[k]] = false;
    }
    bool free(int i) {
      for (final j in geo.coveredBy[i]) {
        if (alive[j]) return false;
      }
      return true;
    }

    final order = <int>[];
    final left = List.of(alive);
    while (order.length < n) {
      final cands = [for (var i = 0; i < layout.size; i++) if (left[i] && alive[i] && free(i)) i];
      final pick = cands[rng.nextInt(cands.length)];
      order.add(pick);
      left[pick] = false;
      alive[pick] = false; // bir sonraki adımda altındakiler açılır
    }
    final pool = List.generate(TileFace.count, (f) => f)..shuffle();
    rng.shuffle(pool);
    final faces = List.filled(layout.size, -1);
    for (var k = 0; k < order.length; k++) {
      faces[order[k]] = pool[(k ~/ 3) % distinct.clamp(3, TileFace.count)];
    }
    final g = TrayGame._(layout, geo, faces)..plan = order;
    for (var i = 0; i < layout.size; i++) {
      if (faces[i] < 0) g.present[i] = false;
    }
    return g;
  }

  bool isFree(int i) {
    if (!present[i]) return false;
    for (final j in geo.coveredBy[i]) {
      if (present[j]) return false;
    }
    return true;
  }

  int get remaining => present.where((p) => p).length;
  bool get won => remaining == 0 && tray.isEmpty;
  bool get lost => tray.length >= traySize;

  /// Taşı tepsiye al. Patlayan üçlüyü (yoksa boş liste) döner; alınamazsa null.
  List<int>? take(int i) {
    if (!isFree(i) || lost) return null;
    present[i] = false;
    final f = faces[i];
    var at = tray.lastIndexWhere((t) => faces[t] == f);
    at = at < 0 ? tray.length : at + 1;
    tray.insert(at, i);
    final same = [for (final t in tray) if (faces[t] == f) t];
    var cleared = <int>[];
    if (same.length >= 3) {
      cleared = same.take(3).toList();
      tray.removeWhere(cleared.contains);
    }
    _undo.add((i, cleared));
    return cleared;
  }

  bool get canUndo => _undo.isNotEmpty;

  /// Son hamleyi geri al (patlayan üçlü tepsiye geri döner).
  int? undo() {
    if (_undo.isEmpty) return null;
    final (i, cleared) = _undo.removeLast();
    for (final t in cleared) {
      if (t != i) tray.add(t);
    }
    tray.remove(i);
    tray.sort((a, b) => faces[a].compareTo(faces[b]));
    present[i] = true;
    return i;
  }

  /// İpucu: önce tepsideki ikiliyi tamamla; sonra tepside ve tahtada (açık)
  /// en az üç tane olan yüzü seç; yoksa kazanan plandaki sıradaki taş.
  int? hint() {
    final inTray = <int, int>{};
    for (final t in tray) {
      inTray[faces[t]] = (inTray[faces[t]] ?? 0) + 1;
    }
    final freeBy = <int, List<int>>{};
    for (var i = 0; i < faces.length; i++) {
      if (isFree(i)) freeBy.putIfAbsent(faces[i], () => []).add(i);
    }
    // 1) Tepsideki ikiliyi tamamla
    for (final e in inTray.entries) {
      if (e.value == 2 && freeBy.containsKey(e.key)) return freeBy[e.key]!.first;
    }
    // 2) Tamamlanabilecek yüz (tepside + açıkta >= 3), tepside olanı öne al
    int? best;
    var bestScore = -1;
    for (final e in freeBy.entries) {
      final have = (inTray[e.key] ?? 0) + e.value.length;
      if (have < 3) continue;
      final score = (inTray[e.key] ?? 0) * 10 + e.value.length;
      if (score > bestScore) {
        bestScore = score;
        best = e.value.first;
      }
    }
    if (best != null && tray.length <= traySize - 3 + (inTray[faces[best]] ?? 0)) return best;
    // 3) Tepside zaten başlamış olan yüzü kazanan plan sırasına göre tamamla
    for (final i in plan) {
      if (isFree(i) && (inTray[faces[i]] ?? 0) > 0) return i;
    }
    // 4) Kazanan plandaki ilk uygun taş (tepside en az 3 boş yer varsa güvenli)
    if (tray.length <= traySize - 3) {
      for (final i in plan) {
        if (isFree(i)) return i;
      }
    }
    for (final e in inTray.entries) {
      if (freeBy.containsKey(e.key)) return freeBy[e.key]!.first;
    }
    for (final i in plan) {
      if (isFree(i)) return i;
    }
    return best ?? (freeBy.isEmpty ? null : freeBy.values.first.first);
  }

  /// Tahtadaki taşların yüzlerini karıştır.
  void shuffle(Rng rng) {
    final idx = [for (var i = 0; i < faces.length; i++) if (present[i]) i];
    final fs = [for (final i in idx) faces[i]];
    rng.shuffle(fs);
    for (var k = 0; k < idx.length; k++) {
      faces[idx[k]] = fs[k];
    }
  }
}
