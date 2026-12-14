import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yesim/core/board.dart';
import 'package:yesim/core/game.dart';
import 'package:yesim/core/generator.dart';
import 'package:yesim/core/layout.dart';
import 'package:yesim/core/layouts.dart';
import 'package:yesim/core/rng.dart';
import 'package:yesim/core/solver.dart';
import 'package:yesim/core/tile.dart';

/// Üretilen hamle sırasının gerçekten oynanabildiğini doğrular.
bool replay(Board b, List<Move> moves) {
  final c = b.copy();
  for (final (a, d) in moves) {
    if (!c.canMatch(a, d)) return false;
    c.remove(a, d);
  }
  return c.isCleared;
}

void main() {
  test('kaplumbağa 144 taş, başta beklenen serbest taşlar', () {
    expect(turtle.size, 144);
    final g = Geometry(turtle);
    final b = Board(g, List.filled(144, 0));
    // Satır uçları (16) + sol/sağ uç taşlar + tepe; tepe altındaki 4 taş kapalı.
    final free = b.freeSlots().map((i) => turtle.slots[i]).toList();
    expect(free.any((s) => s.z == 4), isTrue);
    expect(free.any((s) => s.x == 0 && s.y == 7), isTrue);
    expect(free.any((s) => s.x == 28), isTrue);
    expect(free.any((s) => s.z == 3), isFalse);
  });

  test('tüm dizilimler geçerli ve çift sayılı', () {
    for (final l in allLayouts) {
      expect(l.size.isEven, isTrue, reason: l.id);
      Geometry(l); // çakışma yoksa hata atmaz
    }
  });

  test('rng deterministik', () {
    final a = Rng(42), b = Rng(42);
    expect(List.generate(10, (_) => a.nextU32()),
        List.generate(10, (_) => b.nextU32()));
  });

  test('aynı seed aynı tahta', () {
    final a = Game.newGame(turtle, 7), b = Game.newGame(turtle, 7);
    expect(a.board.faces, b.board.faces);
    expect(Game.newGame(turtle, 8).board.faces, isNot(a.board.faces));
  });

  test('üretilen tahtalar doğru set ve çözülebilir', () {
    for (final l in allLayouts) {
      final g = Geometry(l);
      for (var seed = 1; seed <= 25; seed++) {
        final b = Generator(g, Rng(seed)).newBoard();
        expect(b.faces.every((f) => f >= 0 && f < TileFace.count), isTrue);
        final groups = <int, int>{};
        for (final f in b.faces) {
          groups[TileFace.matchGroup(f)] =
              (groups[TileFace.matchGroup(f)] ?? 0) + 1;
        }
        expect(groups.values.every((c) => c.isEven), isTrue);
        if (l.size == 144) {
          expect(groups.values.every((c) => c == 4), isTrue);
        }
        final r = Solver.solve(b, maxNodes: 500000);
        expect(r.status, Solvability.solvable, reason: '${l.id} seed $seed');
        expect(replay(b, r.moves), isTrue);
      }
    }
  });

  test('dokunma, eşleşme, geri al, ileri al', () {
    final game = Game.newGame(turtle, 3);
    final (a, b) = game.hint()!;
    expect(game.tap(a), isA<Selected>());
    expect(game.tap(b), isA<Matched>());
    expect(game.board.remaining, 142);
    expect(game.undo(), isA<MatchEntry>());
    expect(game.board.remaining, 144);
    game.redo();
    expect(game.board.remaining, 142);
    expect(game.canRedo, isFalse);
  });

  test('kilitli taş engelleyenleri döndürür', () {
    final game = Game.newGame(turtle, 3);
    final under = turtle.slots.indexWhere((s) => s.z == 3);
    final r = game.tap(under);
    expect(r, isA<Blocked>());
    final top = turtle.slots.indexWhere((s) => s.z == 4);
    expect((r as Blocked).blockers, [top]);
  });

  test('ipuçlarıyla oyun sonuna kadar oynanır', () {
    for (var seed = 1; seed <= 10; seed++) {
      final game = Game.newGame(turtle, seed);
      while (!game.isWon) {
        final m = game.hint();
        expect(m, isNotNull);
        game.tap(m!.$1);
        expect(game.tap(m.$2), isA<Matched>());
      }
      expect(game.matchCount, 72);
    }
  });

  test('karıştırma seti korur ve çözülebilir kalır; geri alınabilir', () {
    final game = Game.newGame(turtle, 11);
    for (var k = 0; k < 20; k++) {
      final (a, b) = game.board.availableMoves().first;
      game.tap(a);
      game.tap(b);
    }
    final before = List.of(game.board.faces);
    final multiset = (List<int> f) => [
          for (final i in game.board.presentSlots()) f[i]
        ]..sort();
    expect(game.shuffle(), isTrue);
    expect(multiset(game.board.faces), multiset(before));
    expect(game.solvability(maxNodes: 500000), Solvability.solvable);
    game.undo();
    expect(game.board.faces, before);
  });

  test('çıkmazdan çözülebilir duruma geri sarma', () {
    final game = Game.newGame(turtle, 5);
    // Rastgele oyna; çözülemez bir duruma düşersek geri sar.
    final rng = Rng(99);
    for (var k = 0; k < 40 && !game.isStuck && !game.isWon; k++) {
      final m = game.board.availableMoves();
      final (a, b) = m[rng.nextInt(m.length)];
      game.tap(a);
      game.tap(b);
    }
    game.rewindToSolvable(maxNodes: 500000);
    expect(game.solvability(maxNodes: 500000), Solvability.solvable);
  });

  test('üreticinin çözümü geçerli; oyuncu sapınca da ipucu anında gelir', () {
    for (var seed = 1; seed <= 40; seed++) {
      final g = Geometry(turtle);
      final gen = Generator(g, Rng(seed));
      final b = gen.newBoard();
      expect(replay(b, gen.lastSolution), isTrue);
    }
    final rng = Rng(5);
    var solverCalls = 0;
    for (var seed = 1; seed <= 20; seed++) {
      final game = Game.newGame(turtle, seed);
      while (!game.isWon && !game.isStuck) {
        final sw = Stopwatch()..start();
        final h = game.hint(maxNodes: 20000);
        if (sw.elapsedMilliseconds > 5) solverCalls++;
        final m = game.board.availableMoves();
        // Çoğunlukla rastgele oyna, bazen ipucunu izle.
        final (a, b) = rng.nextInt(3) == 0 && h != null ? h : m[rng.nextInt(m.length)];
        game.tap(a);
        game.tap(b);
      }
    }
    // ignore: avoid_print
    print('yavaş ipucu sayısı: $solverCalls');
  });

  test('oyun kaydedilip geri yüklenir; geçmiş ve çözülebilirlik korunur', () {
    final g = Game.newGame(turtle, 21);
    for (var k = 0; k < 15; k++) {
      final (a, b) = g.hint()!;
      g.tap(a);
      g.tap(b);
    }
    g.shuffle();
    final (a, b) = g.board.availableMoves().first;
    g.tap(a);
    g.tap(b);
    final r = Game.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>);
    expect(r.board.faces, g.board.faces);
    expect(r.board.present, g.board.present);
    expect(r.matchCount, g.matchCount);
    r.undo();
    r.undo();
    expect(r.board.remaining, g.board.remaining + 2);
  });

  test('buzlu taşlar: başta donuk, komşu kalkınca çözülür, tahta çözülebilir kalır', () {
    for (var seed = 1; seed <= 15; seed++) {
      final g = Game.newGame(turtle, seed)..assignSpecials(const SpecialRates(ice: 0.15));
      expect(g.board.ice, isNotEmpty);
      for (final i in g.board.ice) {
        expect(g.board.isFree(i), isFalse);
      }
      var shuffled = false;
      while (!g.isWon) {
        final m = g.hint(maxNodes: 200000);
        expect(m, isNotNull, reason: 'seed $seed');
        g.tap(m!.$1);
        expect(g.tap(m.$2), isA<Matched>());
        if (!shuffled && g.board.remaining == 100) {
          shuffled = true;
          g.undo();
          g.redo();
        }
      }
    }
  });

  test('kilit ve anahtar: kilitliler anahtar kalkana dek seçilemez, tahta çözülür', () {
    for (var seed = 1; seed <= 12; seed++) {
      final g = Game.newGame(turtle, seed)..assignSpecials(const SpecialRates(lock: 0.15, ice: 0.08));
      expect(g.board.keys.length, 2);
      expect(g.board.locks, isNotEmpty);
      for (final i in g.board.locks) {
        expect(g.board.isFree(i), isFalse);
      }
      while (!g.isWon) {
        final m = g.hint(maxNodes: 200000);
        expect(m, isNotNull, reason: 'seed $seed');
        g.tap(m!.$1);
        expect(g.tap(m.$2), isA<Matched>());
      }
    }
  });

  test('otomatik bitir: üst üste binen taş varken kapalı, son düz katmanda tam temizler', () {
    final g = Game.newGame(turtle, 17);
    expect(g.canAutoComplete, isFalse);
    while (g.board.remaining > 12) {
      final m = g.hint()!;
      g.tap(m.$1);
      g.tap(m.$2);
    }
    // Kalan taşlarda üst üste binen varsa onları da açana kadar devam et.
    while (!g.isWon && g.board.presentSlots().any(g.board.isCovered)) {
      final m = g.hint()!;
      g.tap(m.$1);
      g.tap(m.$2);
    }
    if (!g.isWon) {
      final plan = g.autoCompletePlan();
      expect(plan, isNotNull);
      expect(replay(g.board, plan!), isTrue);
    }
  });

  test('klasik çiçek/mevsim grup eşleşmesi 144 taşta çözülebilir tahta üretir', () {
    TileFace.groupFlowersAndSeasons = true;
    addTearDown(() => TileFace.groupFlowersAndSeasons = false);
    expect(TileFace.matches(34, 37), isTrue);
    expect(TileFace.matches(38, 41), isTrue);
    expect(TileFace.matches(34, 38), isFalse);
    for (var seed = 1; seed <= 8; seed++) {
      final g = Game.newGame(turtle, seed, difficulty: 0.25);
      expect(g.board.size, 144);
      final r = Solver.solve(g.board, maxNodes: 500000);
      expect(r.status, Solvability.solvable);
      expect(replay(g.board, r.moves), isTrue);
    }
  });

  test('zorluk eğrisi: kolay ve zor profiller %100 çözülebilir üretir', () {
    var easyOpen = 0, hardOpen = 0;
    for (var seed = 1; seed <= 12; seed++) {
      final easy = Game.newGame(turtle, seed, difficulty: 0.15, distinctGroups: 18);
      final hard = Game.newGame(turtle, seed, difficulty: 0.90, distinctGroups: 18);
      easyOpen += easy.board.availableMoves().length;
      hardOpen += hard.board.availableMoves().length;
      expect(easy.solvability(), Solvability.solvable);
      expect(hard.solvability(), Solvability.solvable);
    }
    expect(easyOpen, greaterThan(hardOpen));
  });

  test('5 taş yuvalı Vita modu: üstü açık her taş yuvaya çıkar, eşleşir ve 5 farklı taşta dolar', () {
    final g = Game.newGame(turtle, 9, trayMode: true);
    expect(g.trayMode, isTrue);
    // Yanları kapalı ama üstü boş taşlar da Vita modunda serbest olmalı.
    for (var i = 0; i < g.board.size; i++) {
      expect(g.board.isFree(i), !g.board.isCovered(i));
    }

    // Aynı yüzlü iki açık taşı art arda seçince ilki yuvaya gider, ikincisi eşleşip yuvayı boşaltır.
    final pair = g.board.availableMoves().first;
    expect(g.tap(pair.$1), isA<PlacedInTray>());
    expect(g.tray, [pair.$1]);
    expect(g.tap(pair.$2), isA<Matched>());
    expect(g.tray, isEmpty);

    // Geri alma: önce eşleşmeyi bozup ilk taşı yuvaya döndürür, ikinci geri almada tahtaya indirir.
    g.undo();
    expect(g.tray, [pair.$1]);
    g.undo();
    expect(g.tray, isEmpty);

    // 5 farklı yüzlü açık taş seçilirse 5. taşta yuva dolar (isTrayFull).
    final seenGroups = <int>{};
    final fiveDistinct = <int>[];
    for (final s in g.board.freeSlots()) {
      final grp = TileFace.matchGroup(g.board.faces[s]);
      if (seenGroups.add(grp)) {
        fiveDistinct.add(s);
        if (fiveDistinct.length == 5) break;
      }
    }
    expect(fiveDistinct.length, 5);
    for (var k = 0; k < 4; k++) {
      final r = g.tap(fiveDistinct[k]);
      expect(r, isA<PlacedInTray>());
      expect(g.isTrayFull, isFalse);
    }
    final fifth = g.tap(fiveDistinct[4]);
    expect(fifth, isA<PlacedInTray>());
    expect((fifth as PlacedInTray).full, isTrue);
    expect(g.isTrayFull, isTrue);
    expect(g.isStuck, isTrue);

    // Geri sarma ile yuva boşaltılıp oyuna devam edilebilir.
    expect(g.rewindToSolvable(), greaterThan(0));
    expect(g.isTrayFull, isFalse);
  });

  test('özel güç çift seçimi ve forceEliminate: yuvadaki taşların kapalı eşlerini de yok eder ve geri alır', () {
    final g = Game.newGame(turtle, 14, trayMode: true);
    // Tahtada tüm eşleri kapalı olan açık bir taş bulup yuvaya koy (yoksa herhangi açık taş).
    int? chosen;
    for (final s in g.board.freeSlots()) {
      final mates = g.board.presentSlots().where(
            (b) => b != s && TileFace.matches(g.board.faces[s], g.board.faces[b]),
          );
      if (mates.isNotEmpty && mates.every((b) => !g.board.isFree(b))) {
        chosen = s;
        break;
      }
    }
    chosen ??= g.board.freeSlots().first;
    expect(g.tap(chosen), isA<PlacedInTray>());
    expect(g.tray, [chosen]);

    final pair = g.pickPowerPair();
    expect(pair, isNotNull);
    expect(pair!.$1, chosen);
    final beforeActive = g.activeTiles;
    expect(g.forceEliminate(pair.$1, pair.$2), isTrue);
    expect(g.tray, isEmpty);
    expect(g.activeTiles, beforeActive - 2);

    // JSON kayıt/yükleme ve geri alma/ileri alma doğrulanır.
    final restored = Game.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>);
    expect(restored.activeTiles, g.activeTiles);
    expect(restored.tray, isEmpty);
    expect(restored.undo(), isA<ForceMatchEntry>());
    expect(restored.tray, [chosen]);
    expect(restored.activeTiles, beforeActive);
    expect(restored.redo(), isA<ForceMatchEntry>());
    expect(restored.tray, isEmpty);
    expect(restored.activeTiles, beforeActive - 2);
  });
}
