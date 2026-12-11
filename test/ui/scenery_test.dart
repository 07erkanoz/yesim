import 'package:flutter_test/flutter_test.dart';
import 'package:yesim/core/levels.dart';
import 'package:yesim/state/progress.dart';
import 'package:yesim/ui/game_screen.dart';

void main() {
  test('adventure changes table lighting and pattern within each chapter', () {
    final first = GameConfig.level(1).scenery;
    final sixth = GameConfig.level(6).scenery;
    final twentieth = GameConfig.level(20).scenery;
    final bamboo = GameConfig.level(21).scenery;

    expect(
      [first.chapter, sixth.chapter, twentieth.chapter, bamboo.chapter],
      [0, 0, 0, 1],
    );
    expect(
      [first.stage, sixth.stage, twentieth.stage, bamboo.stage],
      [0, 1, 3, 0],
    );
    expect({
      first.scene.pattern,
      sixth.scene.pattern,
      twentieth.scene.pattern,
    }, hasLength(3));
  });

  test(
    'free play restores the selected illustration in new and older saves',
    () {
      final theme = tableThemes[2];
      final config = GameConfig(
        mode: GameMode.free,
        layout: levelSpec(1).layout,
        seed: 1,
        title: 'Serbest oyun',
        tableThemeId: theme.id,
        tableTop: theme.top,
        tableBottom: theme.bottom,
        accent: theme.accent,
      );
      final json = config.toJson();

      expect(config.scenery.chapter, 2);
      expect(GameConfig.fromSave({'config': json}).scenery.chapter, 2);
      json.remove('table');
      expect(GameConfig.fromSave({'config': json}).scenery.chapter, 2);
    },
  );

  test('successive Zen boards rotate the background', () {
    final first = GameConfig.zen(0).scenery;
    final second = GameConfig.zen(1).scenery;
    final fourth = GameConfig.zen(3).scenery;
    expect(second.stage, isNot(first.stage));
    expect(fourth.chapter, isNot(first.chapter));
  });
}
