import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yesim/state/progress.dart';
import 'package:yesim/ui/board_view.dart';
import 'package:yesim/ui/game_screen.dart';

void main() {
  testWidgets('dokunmatikte basılı tutunca büyüteç açılır, bırakınca kapanır, seçim yapmaz', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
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
    final board = find.byType(BoardView);
    final c = tester.widget<BoardView>(board).controller;
    final center = tester.getCenter(board);

    final g = await tester.startGesture(center, kind: PointerDeviceKind.touch);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(RawMagnifier), findsOneWidget);
    await g.moveBy(const Offset(12, 8));
    await tester.pump();
    expect(find.byType(RawMagnifier), findsOneWidget);
    await g.up();
    await tester.pump();
    expect(find.byType(RawMagnifier), findsNothing);
    expect(c.game.selected, isNull);

    // Fareyle basılı tutmak büyüteç açmaz.
    final m = await tester.startGesture(center, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 700));
    expect(find.byType(RawMagnifier), findsNothing);
    await m.up();
    await tester.pump(const Duration(milliseconds: 200));
  });
}
