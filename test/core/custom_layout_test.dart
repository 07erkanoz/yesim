import 'package:flutter_test/flutter_test.dart';
import 'package:yesim/core/custom_layout.dart';

void main() {
  test('editör: üst kat desteksiz konamaz, alt kalkınca üstü de kalkar', () {
    final g = EditorGrid();
    expect(g.toggle(2, 2, 1), isFalse, reason: 'altında taş yok');
    expect(g.toggle(2, 2, 0), isTrue);
    expect(g.toggle(2, 2, 1), isTrue);
    expect(g.toggle(2, 2, 2), isTrue);
    expect(g.count, 3);
    expect(g.toggle(2, 2, 1), isTrue); // ortadakini kaldır: üstü de gider
    expect(g.count, 1);
    expect(g.has(2, 2, 2), isFalse);
    expect(g.toggle(10, 0, 0), isFalse, reason: 'ızgara dışı');
  });

  test('editör: sayı kuralları, çözülebilirlik, JSON gidiş-dönüş', () {
    final g = EditorGrid();
    expect(g.problem(), isNotNull);
    for (var x = 0; x < 6; x++) {
      for (var y = 0; y < 4; y++) {
        g.toggle(x, y, 0);
      }
    }
    for (var x = 1; x < 5; x++) {
      for (var y = 1; y < 3; y++) {
        g.toggle(x, y, 1);
      }
    }
    expect(g.count, 32);
    expect(g.problem(), isNull);
    final l = g.toLayout('ozel_0', 'Deneme');
    expect(l.size, 32);
    expect(EditorGrid.dealable(l), isTrue);

    final back = customLayoutFromJson(customLayoutToJson(l), 0)!;
    expect(back.name, 'Deneme');
    expect(back.size, 32);
    final g2 = EditorGrid()..load(back);
    expect(g2.cells, g.cells);

    g.toggle(0, 0, 0);
    expect(g.problem(), contains('çift'));
    expect(customLayoutFromJson({'s': [1, 2]}, 0), isNull);
  });
}
