import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yesim/state/progress.dart';
import 'package:yesim/ui/board_view.dart';
import 'package:yesim/ui/game_screen.dart';

void main() {
  testWidgets('klavye: oklar serbest taşa odaklanır, Enter taşı oynar, Tab gezer', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1280, 800);
    Progress.instance
      ..completed = 12
      ..view3d = false
      ..noSave = true
      ..sound = false;
    await tester.runAsync(() async {
      for (final family in ['Nunito', 'Fraunces']) {
        await (FontLoader(family)..addFont(rootBundle.load('assets/fonts/$family.ttf'))).load();
      }
    });
    await tester.pumpWidget(MaterialApp(theme: ThemeData(fontFamily: 'Nunito'), home: GameScreen(config: GameConfig.level(13))));
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final c = tester.widget<BoardView>(find.byType(BoardView)).controller;

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    final f = c.focused;
    expect(f, isNotNull);
    expect(c.board.isFree(f!), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(c.focused, isNot(f));
    expect(c.board.isFree(c.focused!), isTrue);

    final g = c.focused!;
    final trayBefore = c.game.tray.length;
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final played = c.game.selected == g || c.game.tray.length != trayBefore || !c.board.present[g];
    expect(played, isTrue);
    expect(tester.takeException(), isNull);
  });
}
