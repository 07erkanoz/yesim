import 'board.dart';
import 'generator.dart';
import 'layout.dart';
import 'rng.dart';
import 'solver.dart';
import 'tile.dart';

/// Özel taş türleri (eşleşme kuralını değiştirmez, ödül/sürpriz katar).
abstract final class Special {
  static const none = 0;
  static const gold = 1; // eşleşince yeşim
  static const gift = 2; // eşleşince hediye
  static const mystery = 3; // serbest kalana dek yüzü kapalı
  static const ice = 4; // bir komşusu kalkana dek donmuş
  static const key = 5; // anahtar: eşleşince kilitleri açar
  static const lock = 6; // anahtarlar kalkana dek kilitli
}

/// Özel taş oranları.
class SpecialRates {
  final double gold, gift, mystery, ice, lock;
  const SpecialRates({this.gold = 0, this.gift = 0, this.mystery = 0, this.ice = 0, this.lock = 0});
  static const none = SpecialRates();
}

sealed class HistoryEntry {}

class MatchEntry extends HistoryEntry {
  final int a, b;
  MatchEntry(this.a, this.b);
}

/// 5 taş yuvalı Vita modunda yapılan tek taş seçimi (eşleştiyse [matchedWith] dolu).
class TrayEntry extends HistoryEntry {
  final int slot;
  final int? matchedWith;
  final int matchedAtIndex;
  TrayEntry(this.slot, {this.matchedWith, this.matchedAtIndex = 0});
}

/// Güçlerle (Yıldırım / Ejder Nefesi) doğrudan kaldırılan çift kaydı.
class ForceMatchEntry extends HistoryEntry {
  final int a, b;
  final bool aFromTray;
  final int aTrayIndex;
  ForceMatchEntry(this.a, this.b, {this.aFromTray = false, this.aTrayIndex = 0});
}

class ShuffleEntry extends HistoryEntry {
  final List<int> before, after;

  /// Karıştırma buzları eritir; geri alınınca geri gelir.
  final Set<int> iceBefore;

  /// Karıştırma kilitleri de açar; geri alınınca geri gelir.
  final Set<int> keysBefore, locksBefore;
  ShuffleEntry(this.before, this.after, [this.iceBefore = const {}, this.keysBefore = const {}, this.locksBefore = const {}]);
}

sealed class TapResult {}

class Selected extends TapResult {
  final int slot;
  Selected(this.slot);
}

class Deselected extends TapResult {
  final int slot;
  Deselected(this.slot);
}

class Matched extends TapResult {
  final int a, b;
  Matched(this.a, this.b);
}

class PlacedInTray extends TapResult {
  final int slot;
  final bool full;
  PlacedInTray(this.slot, {required this.full});
}

/// Kilitli taşa dokunuldu; engelleyen taşlar.
class Blocked extends TapResult {
  final int slot;
  final List<int> blockers;
  Blocked(this.slot, this.blockers);
}

class Ignored extends TapResult {}

/// Bir oyunun tüm mantığı. Arayüzden bağımsız, saf Dart.
class Game {
  static const int trayCapacity = 5;

  final Layout layout;
  final int seed;
  final Geometry geo;
  final Board board;
  final bool trayMode;
  final Rng _rng;
  final List<HistoryEntry> _undo = [];
  final List<HistoryEntry> _redo = [];
  final List<int> tray = [];
  int? selected;

  /// Mevcut durum için bilinen bir çözüm (yoksa null). Her geçmiş girdisi
  /// için önceki çözüm saklanır; geri alma anında eski çözüme döner.
  List<Move>? _solution;
  final List<List<Move>?> _solutionStack = [];

  /// Oyunun başlangıçtaki yüzleri (kayıt/geri yükleme için).
  final List<int> initialFaces;

  /// Yuva → özel taş türü.
  final Map<int, int> specials = {};

  int specialOf(int slot) => specials[slot] ?? Special.none;

  /// Özel taşları tohumdan deterministik dağıt. Gizemli taşlar yalnızca
  /// başta kapalı (serbest olmayan) yuvalara konur.
  void assignSpecials(SpecialRates r) {
    specials.clear();
    board.ice.clear();
    board.keys.clear();
    board.locks.clear();
    if (r.gold + r.gift + r.mystery + r.ice + r.lock <= 0) return;
    final rng = Rng(seed ^ 0x5EC1A1);
    final order = List.generate(board.size, (i) => i);
    rng.shuffle(order);
    var gold = (board.size * r.gold).round();
    var gift = (board.size * r.gift).round();
    var mystery = (board.size * r.mystery).round();
    final solL = _solution;
    // Kilit ve anahtar: çözümün başlarındaki bir çift anahtar olur; ondan
    // sonra kalkan taşların bir kısmı kilitlenir. Çözüm sırası korunur.
    if (r.lock > 0 && solL != null && solL.length > 6) {
      var keyStep = (solL.length * 0.2).floor().clamp(1, solL.length - 3);
      while (keyStep < solL.length - 3 && (specials.containsKey(solL[keyStep].$1) || specials.containsKey(solL[keyStep].$2))) {
        keyStep++;
      }
      final (ka, kb) = solL[keyStep];
      if (!specials.containsKey(ka) && !specials.containsKey(kb)) {
        specials[ka] = Special.key;
        specials[kb] = Special.key;
        board.keys.addAll([ka, kb]);
        var locks = (board.size * r.lock).round();
        for (final i in order) {
          if (locks == 0) break;
          if (specials.containsKey(i)) continue;
          final st = solL.indexWhere((m) => m.$1 == i || m.$2 == i);
          if (st > keyStep + 1) {
            specials[i] = Special.lock;
            board.locks.add(i);
            locks--;
          }
        }
      }
    }
    // Buz: yalnızca bilinen çözümde bir komşusu kendisinden önce kalkan
    // taşlara konur; böylece tahta çözülebilir kalır.
    var ice = (board.size * r.ice).round();
    final sol = _solution;
    if (ice > 0 && sol != null) {
      final step = <int, int>{};
      for (var k = 0; k < sol.length; k++) {
        step[sol[k].$1] = k;
        step[sol[k].$2] = k;
      }
      for (final i in order) {
        if (ice == 0) break;
        if (specials.containsKey(i)) continue;
        final nb = geo.neighbors[i];
        if (nb.isEmpty || !step.containsKey(i)) continue;
        final earliest = nb.map((j) => step[j] ?? 1 << 30).reduce((a, b) => a < b ? a : b);
        if (earliest < step[i]!) {
          specials[i] = Special.ice;
          board.ice.add(i);
          ice--;
        }
      }
    }
    for (final i in order) {
      if (specials.containsKey(i)) continue;
      if (mystery > 0 && !board.isFree(i)) {
        specials[i] = Special.mystery;
        mystery--;
      } else if (gold > 0) {
        specials[i] = Special.gold;
        gold--;
      } else if (gift > 0) {
        specials[i] = Special.gift;
        gift--;
      }
    }
  }

  Game._(this.layout, this.seed, this.geo, this.board, this._rng,
      this._solution, {this.trayMode = false})
      : initialFaces = List.of(board.faces) {
    board.topOnly = trayMode;
  }

  /// Bilinen çözümüyle birlikte bir oyunun tahta kopyası (benzetim için).
  factory Game.fromBoard(Game g, Board b) {
    final c = Game._(g.layout, g.seed, g.geo, b, Rng(g.seed ^ 0x55AA),
        g._solution == null ? null : List.of(g._solution!),
        trayMode: g.trayMode);
    c.tray.addAll(g.tray);
    return c;
  }

  /// Kaydedilebilir biçim: dizilim, başlangıç yüzleri ve hamle geçmişi.
  Map<String, dynamic> toJson() => {
        'name': layout.name,
        'slots': [for (final s in layout.slots) [s.x, s.y, s.z]],
        'faces0': initialFaces,
        'seed': seed,
        'trayMode': trayMode,
        'specials': specials.map((k, v) => MapEntry('$k', v)),
        'hist': [
          for (final e in _undo)
            switch (e) {
              MatchEntry(:final a, :final b) => [a, b],
              TrayEntry(:final slot, :final matchedWith, :final matchedAtIndex) => {
                  't': slot,
                  if (matchedWith != null) 'm': matchedWith,
                  if (matchedWith != null) 'mi': matchedAtIndex,
                },
              ForceMatchEntry(:final a, :final b, :final aFromTray, :final aTrayIndex) => {
                  'fa': a,
                  'fb': b,
                  if (aFromTray) 'ft': true,
                  if (aFromTray) 'fi': aTrayIndex,
                },
              ShuffleEntry(:final after) => {'s': after},
            }
        ],
      };

  /// [toJson] çıktısından oyunu geri kurar; geçmiş geri alınabilir kalır.
  static Game fromJson(Map<String, dynamic> j) {
    final slots = [
      for (final s in j['slots'] as List) Slot((s as List)[0] as int, s[1] as int, s[2] as int),
    ];
    final layout = Layout(id: 'kayit', name: j['name'] as String? ?? '', slots: slots);
    final geo = Geometry(layout);
    final faces0 = [for (final f in j['faces0'] as List) f as int];
    final seed = j['seed'] as int? ?? 0;
    final tm = j['trayMode'] as bool? ?? false;
    final g = Game._(layout, seed, geo, Board(geo, faces0), Rng(seed ^ 0x77), null, trayMode: tm);
    ((j['specials'] as Map?) ?? {}).forEach((k, v) => g.specials[int.parse(k as String)] = v as int);
    g.specials.forEach((k, v) {
      if (v == Special.ice) g.board.ice.add(k);
      if (v == Special.key) g.board.keys.add(k);
      if (v == Special.lock) g.board.locks.add(k);
    });
    for (final h in j['hist'] as List) {
      if (h is List) {
        g._apply(MatchEntry(h[0] as int, h[1] as int));
      } else {
        final map = h as Map;
        if (map.containsKey('t')) {
          g._apply(TrayEntry(
            map['t'] as int,
            matchedWith: map['m'] as int?,
            matchedAtIndex: map['mi'] as int? ?? 0,
          ));
        } else if (map.containsKey('fa')) {
          g._apply(ForceMatchEntry(
            map['fa'] as int,
            map['fb'] as int,
            aFromTray: map['ft'] as bool? ?? false,
            aTrayIndex: map['fi'] as int? ?? 0,
          ));
        } else {
          g._apply(ShuffleEntry(List.of(g.board.faces), [for (final f in map['s'] as List) f as int],
              Set.of(g.board.ice), Set.of(g.board.keys), Set.of(g.board.locks)));
        }
      }
    }
    return g;
  }

  factory Game.newGame(
    Layout layout,
    int seed, {
    Geometry? geometry,
    int? distinctGroups,
    double? difficulty,
    bool trayMode = false,
  }) {
    final geo = geometry ?? Geometry(layout);
    final rng = Rng(seed);
    final gen = Generator(geo, rng);
    final board = gen.newBoard(
      distinctGroups: distinctGroups,
      difficulty: difficulty,
    )..topOnly = trayMode;
    return Game._(layout, seed, geo, board, rng, gen.lastSolution, trayMode: trayMode);
  }

  /// Oyuncu (a,b)'yi oynadıktan sonra bilinen çözümü günceller.
  /// Tahta taşları kaldırdıkça serbestlik yalnızca artar; bu yüzden çözümden
  /// bir çifti öne almak geri kalanını bozmaz. Çiftler çaprazlandıysa onarım
  /// denenir ve yeniden oynatılarak doğrulanır.
  List<Move>? _advanceSolution(List<Move>? sol, int a, int b) {
    if (sol == null) return null;
    bool same(Move m, int x, int y) =>
        (m.$1 == x && m.$2 == y) || (m.$1 == y && m.$2 == x);
    final i = sol.indexWhere((m) => same(m, a, b));
    if (i >= 0) return [...sol.sublist(0, i), ...sol.sublist(i + 1)];
    final ia = sol.indexWhere((m) => m.$1 == a || m.$2 == a);
    final ib = sol.indexWhere((m) => m.$1 == b || m.$2 == b);
    if (ia < 0 || ib < 0) return null;
    final c = sol[ia].$1 == a ? sol[ia].$2 : sol[ia].$1;
    final d = sol[ib].$1 == b ? sol[ib].$2 : sol[ib].$1;
    if (!TileFace.matches(board.faces[c], board.faces[d])) return null;
    final late = ia > ib ? ia : ib;
    final repaired = <Move>[
      for (var k = 0; k < sol.length; k++)
        if (k == late) (c, d) else if (k != ia && k != ib) sol[k],
    ];
    return _replays(repaired) ? repaired : null;
  }

  bool _replays(List<Move> moves) {
    final c = board.copy();
    for (final (x, y) in moves) {
      if (!c.canMatch(x, y)) return false;
      c.remove(x, y);
    }
    return c.isCleared;
  }

  int get activeTiles => board.remaining + tray.length;
  bool get isTrayFull => trayMode && tray.length >= trayCapacity;
  bool get isWon => board.isCleared && tray.isEmpty;
  bool get isStuck => trayMode ? isTrayFull : (!board.isCleared && !board.hasMoves);
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  int get matchCount => _undo
      .where((e) =>
          e is MatchEntry ||
          e is ForceMatchEntry ||
          (e is TrayEntry && e.matchedWith != null))
      .length;

  /// Hafıza modu: bütün taşlar yüzü kapalı başlar (gizemli taş gibi çizilir);
  /// hangilerinin açık görüneceğine arayüz karar verir.
  void makeMemory() {
    specials.clear();
    for (var i = 0; i < board.size; i++) {
      specials[i] = Special.mystery;
    }
  }

  TapResult tap(int slot) {
    if (!board.present[slot]) return Ignored();
    if (!board.isFree(slot)) return Blocked(slot, board.blockersOf(slot));
    if (trayMode) {
      if (isTrayFull) return Ignored();
      final mIdx = tray.indexWhere((t) => TileFace.matches(board.faces[t], board.faces[slot]));
      _redo.clear();
      selected = null;
      if (mIdx >= 0) {
        final m = tray[mIdx];
        _apply(TrayEntry(slot, matchedWith: m, matchedAtIndex: mIdx));
        return Matched(m, slot);
      }
      _apply(TrayEntry(slot));
      return PlacedInTray(slot, full: tray.length >= trayCapacity);
    }
    final sel = selected;
    if (sel == null) {
      selected = slot;
      return Selected(slot);
    }
    if (sel == slot) {
      selected = null;
      return Deselected(slot);
    }
    if (TileFace.matches(board.faces[sel], board.faces[slot])) {
      _apply(MatchEntry(sel, slot));
      _redo.clear();
      selected = null;
      return Matched(sel, slot);
    }
    selected = slot;
    return Selected(slot);
  }

  /// İki açık taşı doğrudan eşleştir (sürükle-bırak için).
  bool matchDirect(int a, int b) {
    if (!board.canMatch(a, b)) return false;
    _apply(MatchEntry(a, b));
    _redo.clear();
    selected = null;
    return true;
  }

  /// Özel güçler (Yıldırım / Ejder Nefesi) için: yuvadaki bir taşla tahtadaki
  /// eşini ya da tahtadaki herhangi iki eşleşen taşı doğrudan yok eder.
  bool forceEliminate(int a, int b) {
    if (a == b) return false;
    final aTrayIdx = tray.indexOf(a);
    final bTrayIdx = tray.indexOf(b);
    if (bTrayIdx >= 0 && aTrayIdx < 0) {
      return forceEliminate(b, a);
    }
    if (aTrayIdx >= 0) {
      if (!board.present[b] || !TileFace.matches(board.faces[a], board.faces[b])) {
        return false;
      }
      _apply(ForceMatchEntry(a, b, aFromTray: true, aTrayIndex: aTrayIdx));
      _redo.clear();
      selected = null;
      return true;
    }
    if (!board.present[a] ||
        !board.present[b] ||
        !TileFace.matches(board.faces[a], board.faces[b])) {
      return false;
    }
    _apply(ForceMatchEntry(a, b));
    _redo.clear();
    selected = null;
    return true;
  }

  /// Özel güçlerin vuracağı en uygun eşleşen çifti bulur (önce yuvayı rahatlatır,
  /// sonra açık çiftleri, açık çift yoksa en üst katmandaki eşleşen çifti seçer).
  Move? pickPowerPair() {
    if (isWon) return null;
    final present = board.presentSlots();
    if (trayMode && tray.isNotEmpty) {
      // 1) Yuvadaki taşın açık (serbest) eşi varsa önce onu vur
      for (final t in tray) {
        for (final b in present) {
          if (board.isFree(b) && TileFace.matches(board.faces[t], board.faces[b])) {
            return (t, b);
          }
        }
      }
      // 2) Yuvadaki taşın kapalı eşi varsa en üst katmandakini vur
      for (final t in tray) {
        int? bestB;
        var bestZ = -1;
        for (final b in present) {
          if (TileFace.matches(board.faces[t], board.faces[b])) {
            final z = geo.layout.slots[b].z;
            if (z > bestZ) {
              bestZ = z;
              bestB = b;
            }
          }
        }
        if (bestB != null) return (t, bestB);
      }
    }
    if (!trayMode) {
      final h = hint(maxNodes: 30000);
      if (h != null && board.canMatch(h.$1, h.$2)) return h;
    }
    // 3) Tahta üzerinde açık (serbest) çift varsa en çok taş açanı seç
    final openMoves = board.availableMoves();
    if (openMoves.isNotEmpty) {
      var best = openMoves.first;
      var bestSc = _moveUnlockScore(best.$1, best.$2);
      for (var i = 1; i < openMoves.length; i++) {
        final sc = _moveUnlockScore(openMoves[i].$1, openMoves[i].$2);
        if (sc > bestSc) {
          bestSc = sc;
          best = openMoves[i];
        }
      }
      return best;
    }
    // 4) Hiç açık çift kalmadıysa bile tahtadaki en yüksek katmanlı eşleşen çifti vur
    final byGroup = <int, List<int>>{};
    for (final s in present) {
      byGroup.putIfAbsent(TileFace.matchGroup(board.faces[s]), () => []).add(s);
    }
    Move? fallback;
    var bestZSum = -1;
    for (final g in byGroup.values) {
      if (g.length < 2) continue;
      g.sort((x, y) => geo.layout.slots[y].z.compareTo(geo.layout.slots[x].z));
      final zSum = geo.layout.slots[g[0]].z + geo.layout.slots[g[1]].z;
      if (zSum > bestZSum) {
        bestZSum = zSum;
        fallback = (g[0], g[1]);
      }
    }
    return fallback;
  }

  void _apply(HistoryEntry e, {List<Move>? shuffleSolution}) {
    _solutionStack.add(_solution);
    switch (e) {
      case MatchEntry(:final a, :final b):
        board.remove(a, b);
        _solution = _advanceSolution(_solution, a, b);
      case TrayEntry(:final slot, :final matchedWith, :final matchedAtIndex):
        board.removeOne(slot);
        if (matchedWith != null) {
          if (matchedAtIndex >= 0 &&
              matchedAtIndex < tray.length &&
              tray[matchedAtIndex] == matchedWith) {
            tray.removeAt(matchedAtIndex);
          } else {
            tray.remove(matchedWith);
          }
          _solution = _advanceSolution(_solution, matchedWith, slot);
        } else {
          tray.add(slot);
          _solution = null;
        }
      case ForceMatchEntry(:final a, :final b, :final aFromTray, :final aTrayIndex):
        if (aFromTray) {
          if (aTrayIndex >= 0 && aTrayIndex < tray.length && tray[aTrayIndex] == a) {
            tray.removeAt(aTrayIndex);
          } else {
            tray.remove(a);
          }
          board.removeOne(b);
        } else {
          board.remove(a, b);
        }
        _solution = _advanceSolution(_solution, a, b);
      case ShuffleEntry(:final after):
        board.faces.setAll(0, after);
        board.ice.clear();
        board.keys.clear();
        board.locks.clear();
        _solution = shuffleSolution;
    }
    _undo.add(e);
  }

  HistoryEntry? undo() {
    if (_undo.isEmpty) return null;
    final e = _undo.removeLast();
    _solution = _solutionStack.removeLast();
    switch (e) {
      case MatchEntry(:final a, :final b):
        board.restore(a, b);
      case TrayEntry(:final slot, :final matchedWith, :final matchedAtIndex):
        board.restoreOne(slot);
        if (matchedWith != null) {
          tray.insert(matchedAtIndex.clamp(0, tray.length), matchedWith);
        } else {
          tray.remove(slot);
        }
      case ForceMatchEntry(:final a, :final b, :final aFromTray, :final aTrayIndex):
        if (aFromTray) {
          board.restoreOne(b);
          tray.insert(aTrayIndex.clamp(0, tray.length), a);
        } else {
          board.restore(a, b);
        }
      case ShuffleEntry(:final before, :final iceBefore, :final keysBefore, :final locksBefore):
        board.faces.setAll(0, before);
        board.ice.addAll(iceBefore);
        board.keys.addAll(keysBefore);
        board.locks.addAll(locksBefore);
    }
    _redo.add(e);
    selected = null;
    return e;
  }

  HistoryEntry? redo() {
    if (_redo.isEmpty) return null;
    final e = _redo.removeLast();
    _apply(e);
    selected = null;
    return e;
  }

  /// Kalan taşları çözülebilir biçimde karıştırır.
  bool shuffle() {
    if (trayMode && tray.isNotEmpty) {
      final slots = board.presentSlots();
      if (slots.isEmpty) return false;
      final pool = [for (final s in slots) board.faces[s]];
      _rng.shuffle(pool);
      // Yuvadaki taşların eşlerini tahtanın en üst açık yuvalarına yerleştir ki
      // karıştırma sonrası yuva hemen boşaltılabilsin.
      final free = board.freeSlots();
      _rng.shuffle(free);
      var fi = 0;
      for (final t in tray) {
        if (fi >= free.length) break;
        final pi = pool.indexWhere((f) => TileFace.matches(f, board.faces[t]));
        if (pi >= 0) {
          final targetSlotIdx = slots.indexOf(free[fi]);
          if (targetSlotIdx >= 0) {
            final tmp = pool[targetSlotIdx];
            pool[targetSlotIdx] = pool[pi];
            pool[pi] = tmp;
            fi++;
          }
        }
      }
      final after = List.of(board.faces);
      for (var k = 0; k < slots.length; k++) {
        after[slots[k]] = pool[k];
      }
      _apply(ShuffleEntry(List.of(board.faces), after, Set.of(board.ice), Set.of(board.keys), Set.of(board.locks)));
      _redo.clear();
      selected = null;
      return true;
    }
    final gen = Generator(geo, _rng);
    final after = gen.reshuffle(board);
    if (after == null) return false;
    _apply(ShuffleEntry(List.of(board.faces), after, Set.of(board.ice), Set.of(board.keys), Set.of(board.locks)),
        shuffleSolution: gen.lastSolution);
    _redo.clear();
    selected = null;
    return true;
  }

  /// Bir hamlenin tahtada yeni açacağı taşlara göre öncelik puanı.
  int _moveUnlockScore(int a, int b) {
    var score = (geo.layout.slots[a].z + geo.layout.slots[b].z) * 4;
    if (specialOf(a) == Special.key || specialOf(b) == Special.key) score += 40;
    final candidates = <int>{
      ...geo.covers[a],
      ...geo.covers[b],
      ...geo.left[a],
      ...geo.right[a],
      ...geo.left[b],
      ...geo.right[b],
      ...geo.neighbors[a],
      ...geo.neighbors[b],
    };
    final freeBefore = <int>{
      for (final j in candidates)
        if (j != a && j != b && board.present[j] && board.isFree(j)) j,
    };
    board.remove(a, b);
    for (final j in candidates) {
      if (j != a &&
          j != b &&
          board.present[j] &&
          !freeBefore.contains(j) &&
          board.isFree(j)) {
        score += 12;
      }
    }
    board.restore(a, b);
    return score;
  }

  /// Akıllı ipucu: çözüm yolunu bozmayan açık hamleler arasından en çok yeni
  /// taş açacak hamleyi önceliklendirir; çözücü karar veremezse mevcut
  /// hamlelerden en çok taş açanı seçer.
  Move? hint({int maxNodes = 50000}) {
    if (trayMode) {
      final free = board.freeSlots();
      // 1) Önce yuvadaki bir taşı hemen temizleyecek açık taşı öner.
      for (final t in tray) {
        for (final b in free) {
          if (TileFace.matches(board.faces[t], board.faces[b])) {
            return (t, b);
          }
        }
      }
      // 2) Yuvada en az 2 boş yer varsa yüzeydeki en çok taş açan çifti öner.
      if (tray.length <= trayCapacity - 2) {
        final moves = board.availableMoves();
        if (moves.isNotEmpty) {
          var best = moves.first;
          var bestScore = _moveUnlockScore(best.$1, best.$2);
          for (var i = 1; i < moves.length; i++) {
            final sc = _moveUnlockScore(moves[i].$1, moves[i].$2);
            if (sc > bestScore) {
              bestScore = sc;
              best = moves[i];
            }
          }
          return best;
        }
        // 3) Yüzeyde hazır çift yoksa, altından eş çıkaracak bir yüzey taşını öner.
        if (free.isNotEmpty) {
          final surfaceGroups = {for (final s in free) TileFace.matchGroup(board.faces[s]): s};
          final trayGroups = {for (final t in tray) TileFace.matchGroup(board.faces[t]): t};
          for (final a in free) {
            for (final under in geo.covers[a]) {
              if (!board.present[under]) continue;
              final ug = TileFace.matchGroup(board.faces[under]);
              if (trayGroups.containsKey(ug)) return (trayGroups[ug]!, a);
              final mate = surfaceGroups[ug];
              if (mate != null && mate != a) return (a, mate);
              if (TileFace.matches(board.faces[a], board.faces[under])) return (a, under);
            }
          }
          return (free.first, free.first);
        }
      }
      return null;
    }
    if (_solution == null) {
      final r = Solver.solve(board, maxNodes: maxNodes);
      if (r.status == Solvability.solvable) _solution = r.moves;
    }
    final sol = _solution;
    if (sol != null && sol.isNotEmpty) {
      Move? best;
      var bestScore = -1;
      for (final m in sol) {
        if (!board.canMatch(m.$1, m.$2)) continue;
        final sc = _moveUnlockScore(m.$1, m.$2);
        if (sc > bestScore) {
          bestScore = sc;
          best = m;
        }
      }
      if (best != null) return best;
      if (board.canMatch(sol.first.$1, sol.first.$2)) return sol.first;
    }
    final moves = board.availableMoves();
    if (moves.isEmpty) return null;
    var best = moves.first;
    var bestScore = _moveUnlockScore(best.$1, best.$2);
    for (var i = 1; i < moves.length; i++) {
      final sc = _moveUnlockScore(moves[i].$1, moves[i].$2);
      if (sc > bestScore) {
        bestScore = sc;
        best = moves[i];
      }
    }
    return best;
  }

  /// Otomatik Bitir için kalan tüm taşları temizleyen doğrulanmış hamle sırası.
  /// Üst üste binen, donmuş veya kilitli taş varken null döner.
  List<Move>? autoCompletePlan() {
    if (isWon || isTrayFull) return null;
    if (trayMode) {
      if (activeTiles > 14) return null;
      for (var i = 0; i < board.size; i++) {
        if (!board.present[i]) continue;
        if (board.isCovered(i) || board.isFrozen(i) || board.isLocked(i)) {
          return null;
        }
      }
      final remBoard = List<int>.of(board.presentSlots());
      final plan = <Move>[];
      // Önce yuvadaki taşları eşleriyle eşleştir.
      for (final t in tray) {
        final idx = remBoard.indexWhere((b) => TileFace.matches(board.faces[t], board.faces[b]));
        if (idx < 0) return null;
        plan.add((t, remBoard.removeAt(idx)));
      }
      // Kalan tahta taşlarını gruplarına göre çiftle.
      final byGroup = <int, List<int>>{};
      for (final b in remBoard) {
        byGroup.putIfAbsent(TileFace.matchGroup(board.faces[b]), () => []).add(b);
      }
      for (final g in byGroup.values) {
        if (g.length.isOdd) return null;
        for (var k = 0; k + 1 < g.length; k += 2) {
          plan.add((g[k], g[k + 1]));
        }
      }
      return plan.isEmpty ? null : plan;
    }
    if (board.isCleared) return null;
    var allFree = true;
    for (var i = 0; i < board.size; i++) {
      if (!board.present[i]) continue;
      if (board.isCovered(i) || board.isFrozen(i) || board.isLocked(i)) {
        return null;
      }
      if (!board.isFree(i)) allFree = false;
    }
    if (!allFree && board.remaining > 16) return null;

    final sol = _solution;
    if (sol != null && sol.length * 2 == board.remaining && _replays(sol)) {
      return List.of(sol);
    }
    if (allFree) {
      final byGroup = <int, List<int>>{};
      for (var i = 0; i < board.size; i++) {
        if (board.present[i]) {
          byGroup.putIfAbsent(TileFace.matchGroup(board.faces[i]), () => []).add(i);
        }
      }
      final plan = <Move>[];
      for (final g in byGroup.values) {
        if (g.length.isOdd) return null;
        for (var k = 0; k + 1 < g.length; k += 2) {
          plan.add((g[k], g[k + 1]));
        }
      }
      if (_replays(plan)) {
        _solution = plan;
        return plan;
      }
    }
    final r = Solver.solve(board, maxNodes: 8000);
    if (r.status == Solvability.solvable && _replays(r.moves)) {
      _solution = r.moves;
      return List.of(r.moves);
    }
    return null;
  }

  bool get canAutoComplete => autoCompletePlan() != null;

  /// Çözüm biliniyorsa anında; değilse çözücüyle (bulursa saklar).
  Solvability solvability({int maxNodes = 50000}) {
    if (_solution != null) return Solvability.solvable;
    final r = Solver.solve(board, maxNodes: maxNodes);
    if (r.status == Solvability.solvable) _solution = r.moves;
    return r.status;
  }

  /// Çözülebilir son duruma kadar geri alır. Geri alınan adım sayısı.
  int rewindToSolvable({int maxNodes = 50000}) {
    if (trayMode) {
      var steps = 0;
      while (_undo.isNotEmpty && (isTrayFull || tray.isNotEmpty)) {
        undo();
        steps++;
        if (!isTrayFull && steps >= 2) break;
      }
      return steps;
    }
    var steps = 0;
    while (_undo.isNotEmpty &&
        solvability(maxNodes: maxNodes) == Solvability.unsolvable) {
      undo();
      steps++;
    }
    return steps;
  }
}
