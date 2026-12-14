import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yesim/state/progress.dart';
import 'package:yesim/ui/board_controller.dart' show vitaTrayRect;
import 'package:yesim/ui/board_view.dart';
import 'package:yesim/ui/game_screen.dart';

void main() {
  testWidgets('the board gets the remaining window and survives resizing', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(744, 826);

    final progress = Progress.instance
      ..completed = 12
      ..view3d = false
      ..noSave = true
      ..sound = false;
    progress.powerCounts['lightning'] = 1;
    addTearDown(() {
      progress.view3d = false;
      progress.powerCounts.remove('lightning');
    });
    await tester.runAsync(() async {
      for (final family in ['Nunito', 'Fraunces']) {
        final font = FontLoader(family)
          ..addFont(rootBundle.load('assets/fonts/$family.ttf'));
        await font.load();
      }
    });

    Future<void> frames(int count) async {
      for (var i = 0; i < count; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(tester.takeException(), isNull);
    }

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Nunito'),
        home: GameScreen(config: GameConfig.level(13)),
      ),
    );
    await frames(100);
    final boardFinder = find.byType(BoardView);
    final controller = tester.widget<BoardView>(boardFinder).controller;
    final game = controller.game;
    expect(find.text('Yıldırım'), findsOneWidget);
    expect(tester.getSize(boardFinder).height, greaterThanOrEqualTo(826 - 110));

    for (final screen in [
      const Size(320, 650),
      const Size(1440, 900),
      const Size(844, 390),
      const Size(390, 844),
    ]) {
      tester.view.physicalSize = screen;
      await frames(4);
      expect(tester.widget<BoardView>(boardFinder).controller.game, same(game));
      final viewport = Offset.zero & tester.getSize(boardFinder);
      final wide = screen.width >= 700 && screen.width >= screen.height * 1.5;
      expect(
        viewport.width,
        wide ? greaterThanOrEqualTo(screen.width - 67) : screen.width,
      );
      if (wide)
        expect(viewport.height, greaterThanOrEqualTo(screen.height - 54));
      expect(viewport.height, greaterThanOrEqualTo(screen.height - 110));
      for (final slot in controller.board.presentSlots()) {
        final tile = controller.slotRect(slot);
        final topLeft = controller.toView(tile.topLeft);
        final bottomRight = controller.toView(tile.bottomRight);
        expect(viewport.contains(topLeft), isTrue);
        expect(viewport.contains(bottomRight), isTrue);
        if (controller.game.trayMode) {
          final tray = vitaTrayRect(viewport.size);
          expect(topLeft.dy, greaterThanOrEqualTo(tray.bottom));
        }
      }
    }

    await tester.tap(find.byTooltip('Güçler'));
    await frames(8);
    final before = controller.board.remaining;
    await tester.tap(find.text('Yıldırım · 1'));
    await frames(28);
    expect(progress.power('lightning'), 0);
    expect(controller.board.remaining, before - 2);

    await tester.tap(find.byTooltip('Tahta görünümü'));
    await frames(8);
    await tester.tap(find.text('3B görünüm'));
    await frames(35);
    expect(controller.mode3d, isTrue);
    expect(controller.quads3d, isNotEmpty);
    final viewport = Offset.zero & tester.getSize(boardFinder);
    for (final tile in controller.quads3d.values) {
      for (final corner in tile) {
        expect(viewport.contains(corner), isTrue);
      }
    }

    await tester.tap(find.byTooltip('Tahta görünümü'));
    await frames(8);
    await tester.tap(find.text('Yakınlaş'));
    await frames(15);
    expect(controller.userZoom, greaterThan(1));

    await tester.tap(find.byTooltip('Tahta görünümü'));
    await frames(8);
    await tester.tap(find.text('Tahtayı sığdır'));
    await frames(35);
    expect(controller.userZoom, closeTo(1, .01));
    expect(controller.game, same(game));

    await tester.pumpWidget(const SizedBox.shrink());
    await frames(10);
  });

  testWidgets('drag-to-match, super combo scoring, undo rollback and auto-complete work', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);

    Progress.instance
      ..completed = 5
      ..view3d = false
      ..largeTiles = true
      ..noSave = true
      ..sound = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Nunito'),
        home: GameScreen(config: GameConfig.level(1)),
      ),
    );
    for (var i = 0; i < 45; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final boardFinder = find.byType(BoardView);
    final c = tester.widget<BoardView>(boardFinder).controller;

    // Katman çizim sırası z -> y -> x kuralına uymalı.
    final slots = c.geo.layout.slots;
    for (var k = 1; k < c.drawOrder.length; k++) {
      final a = slots[c.drawOrder[k - 1]], b = slots[c.drawOrder[k]];
      final ordered = a.z < b.z ||
          (a.z == b.z && (a.y < b.y || (a.y == b.y && a.x <= b.x)));
      expect(ordered, isTrue);
    }

    // 5 taş yuvalı Vita modu varsayılan açık olmalı: ilk dokunuş yuvaya koyar, eşi temizler.
    expect(c.game.trayMode, isTrue);
    final before = c.game.activeTiles;
    final pair = c.board.availableMoves().first;
    c.tapAt(c.toView(c.slotRect(pair.$1).center));
    expect(c.game.tray, [pair.$1]);
    c.tapAt(c.toView(c.slotRect(pair.$2).center));
    expect(c.game.tray, isEmpty);
    expect(c.game.activeTiles, before - 2);
    expect(c.score, 100);

    // Sürükle-eşleştir (drag-to-match) ve Super Combo x2 (+200), geri alınca düşer.
    final pair2 = c.board.availableMoves().first;
    c.dragStart(c.toView(c.slotRect(pair2.$1).center));
    c.dragUpdate(c.toView(c.slotRect(pair2.$2).center));
    c.dragEnd();
    expect(c.combo, 2);
    expect(c.score, 300);
    expect(c.comboRemaining, greaterThan(0));
    c.undo();
    expect(c.score, 100);

    // Kalan taşlar düzleşince Otomatik Bitir devreye girer ve oyunu kazanır.
    var guard = 0;
    while (!c.isWon && !c.canAutoComplete && guard++ < 200) {
      final m = c.game.hint();
      if (m == null) break;
      if (!c.game.tray.contains(m.$1) && c.board.present[m.$1]) {
        c.tapAt(c.toView(c.slotRect(m.$1).center));
      }
      if (m.$2 != m.$1 && c.board.present[m.$2]) {
        c.tapAt(c.toView(c.slotRect(m.$2).center));
      }
    }
    if (!c.isWon) {
      expect(c.startAutoComplete(), isTrue);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }
    expect(c.isWon, isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('all 4 special powers work in 5-slot tray mode and combo lives in top bar', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(744, 826);

    final progress = Progress.instance
      ..completed = 20
      ..view3d = false
      ..classicSolitaire = false
      ..noSave = true
      ..sound = false;
    progress.powerCounts
      ..['lightning'] = 2
      ..['lantern'] = 2
      ..['hourglass'] = 2
      ..['dragon'] = 2;
    addTearDown(() {
      progress.powerCounts.clear();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(fontFamily: 'Nunito'),
        home: GameScreen(config: GameConfig.level(20)),
      ),
    );
    for (var i = 0; i < 45; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final boardFinder = find.byType(BoardView);
    final c = tester.widget<BoardView>(boardFinder).controller;
    final trayRect = vitaTrayRect(tester.getSize(boardFinder));

    // Bölüm 20 katlanabilir ekran boyutunda bile ahşap yuva ile tahta taşları çakışmamalı.
    for (final slot in c.board.presentSlots()) {
      final topLeft = c.toView(c.slotRect(slot).topLeft);
      expect(topLeft.dy, greaterThanOrEqualTo(trayRect.bottom));
    }

    // Yuvaya 2 farklı taş koy.
    final free = c.board.freeSlots();
    c.tapAt(c.toView(c.slotRect(free[0]).center));
    final secondFree = free.firstWhere(
      (s) => s != free[0] && c.board.faces[s] != c.board.faces[free[0]],
    );
    c.tapAt(c.toView(c.slotRect(secondFree).center));
    expect(c.game.tray.length, 2);

    // 1) Fener: yuvadaki taşlar ve tahtadaki eşleri aydınlanır.
    await tester.tap(find.text('Fener'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(progress.power('lantern'), 1);
    expect(c.lantern.isNotEmpty, isTrue);
    expect(c.trayLantern.isNotEmpty, isTrue);

    // 2) Kum Saati: süre donar ve kombo penceresi genişler.
    await tester.tap(find.text('Kum Saati'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(progress.power('hourglass'), 1);
    expect(c.timeFrozen, isTrue);
    expect(c.effectiveComboWindow, greaterThanOrEqualTo(12.0));

    // 3) Yıldırım: yuvadaki bir taşı tahtadaki eşiyle (kapalı olsa dahi) yok eder.
    final beforeLightning = c.game.activeTiles;
    await tester.tap(find.text('Yıldırım'));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(progress.power('lightning'), 1);
    expect(c.game.activeTiles, beforeLightning - 2);
    expect(c.game.tray.length, 1);

    // 4) Ejder Nefesi: kalan yuva taşını ve tahtadan 2 çifti daha toplam 3 çift (6 taş) yok eder.
    final beforeDragon = c.game.activeTiles;
    await tester.tap(find.text('Ejder Nefesi'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(progress.power('dragon'), 1);
    expect(c.game.activeTiles, beforeDragon - 6);
    expect(c.game.tray, isEmpty);
    expect(c.combo, greaterThanOrEqualTo(2));

    // Aktif kombo yazısı üst çubukta görünmeli, tahta alanındaki ahşap yuvanın üstünde olmamalı.
    final comboFinder = find.textContaining('KOMBO x');
    expect(comboFinder, findsOneWidget);
    final boardTopGlobal = tester.getTopLeft(boardFinder).dy;
    expect(tester.getBottomRight(comboFinder).dy, lessThanOrEqualTo(boardTopGlobal));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 4));
  });
}
