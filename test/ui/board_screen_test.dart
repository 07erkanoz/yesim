import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:yesim/state/progress.dart';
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
        expect(viewport.contains(controller.toView(tile.topLeft)), isTrue);
        expect(viewport.contains(controller.toView(tile.bottomRight)), isTrue);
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
}
