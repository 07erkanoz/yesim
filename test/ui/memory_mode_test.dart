import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yesim/core/tile.dart';
import 'package:yesim/state/progress.dart';
import 'package:yesim/ui/board_view.dart';
import 'package:yesim/ui/game_screen.dart';

void main() {
  testWidgets('Hafıza: yüzler kapalı başlar, yanlış çift kapanır, doğru çift kalkar', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    Progress.instance
      ..noSave = true
      ..sound = false
      ..view3d = false;
    await tester.runAsync(() async {
      for (final family in ['Nunito', 'Fraunces']) {
        await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/$family.ttf'))).load();
      }
    });
    await tester.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'Nunito'), home: GameScreen(config: GameConfig.memory(0))));
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final c = tester.widget<BoardView>(find.byType(BoardView)).controller;
    expect(c.memory, isTrue);
    expect(c.game.trayMode, isFalse);
    final b = c.board;
    final free = b.freeSlots().where((i) => b.present[i]).toList();
    expect(free.every(c.isHiddenMystery), isTrue, reason: 'başta hiçbir yüz görünmemeli');

    Future<void> tap(int i) async {
      c.tapAt(c.toView(c.slotRect(i).center));
      await tester.pump(const Duration(milliseconds: 50));
    }

    // Eş olmayan iki serbest taş
    int? a, x;
    for (final i in free) {
      for (final j in free) {
        if (i != j && !TileFace.matches(b.faces[i], b.faces[j])) {
          a = i;
          x = j;
          break;
        }
      }
      if (a != null) break;
    }
    await tap(a!);
    await tap(x!);
    expect(c.isHiddenMystery(a), isFalse);
    expect(c.isHiddenMystery(x), isFalse);
    expect(c.memoryMisses, 1);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 50));
    expect(c.isHiddenMystery(a), isTrue);
    expect(c.isHiddenMystery(x), isTrue);
    expect(c.game.selected, isNull);

    // Eş olan iki serbest taş
    final pair = b.availableMoves().first;
    final before = b.remaining;
    await tap(pair.$1);
    await tap(pair.$2);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(b.remaining, before - 2);
    expect(c.memoryMisses, 1);
    expect(tester.takeException(), isNull);
  });
}
