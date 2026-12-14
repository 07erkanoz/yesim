import 'package:flutter_test/flutter_test.dart';
import 'package:yesim/core/game.dart';
import 'package:yesim/core/layout.dart';
import 'package:yesim/core/layout_gen.dart';
import 'package:yesim/core/levels.dart';

void main() {
  test('tüm biçimler geçerli çift dizilim üretir', () {
    for (final sh in shapes.keys) {
      for (var cols = 4; cols <= 8; cols++) {
        final l = generateLayout('t', 't',
            GenParams(cols: cols, rows: cols + 2, layers: 4, shape: sh, offsetChance: 0.5, seed: cols));
        expect(l.size.isEven, isTrue);
        Geometry(l);
      }
    }
  });

  test('ilk 160 bölüm geçerli, çözülebilir ve zorluk artar', () {
    final sizes = <int>[];
    for (var n = 1; n <= 160; n++) {
      final s = levelSpec(n);
      expect(s.layout.size, greaterThanOrEqualTo(8), reason: 'bölüm $n');
      expect(s.layout.size, lessThanOrEqualTo(144));
      final geo = Geometry(s.layout);
      expect(
        geo.maxZ,
        lessThanOrEqualTo(s.type == LevelType.boss ? 3 : 2),
        reason: 'bölüm $n çok fazla katman içeriyor (${geo.maxZ + 1})',
      );
      // Ardışık iki katmanda (z ve z+1) aynı (x, y) üzerinde üst üste binip alttaki taşı gizleyen çift olmamalı.
      for (var i = 0; i < s.layout.slots.length; i++) {
        final a = s.layout.slots[i];
        for (var j = i + 1; j < s.layout.slots.length; j++) {
          final b = s.layout.slots[j];
          expect(
            (a.z - b.z).abs() == 1 && a.x == b.x && a.y == b.y,
            isFalse,
            reason: 'bölüm $n ardışık katmanda aynı (x,y) taşı içeriyor: $a ve $b',
          );
        }
      }
      final g = Game.newGame(s.layout, s.seed, distinctGroups: s.distinctGroups);
      // Üreticinin çözümüyle sonuna kadar oynanabilmeli.
      while (!g.isWon) {
        final m = g.hint(maxNodes: 1)!;
        g.tap(m.$1);
        expect(g.tap(m.$2), isA<Matched>(), reason: 'bölüm $n');
      }
      sizes.add(s.layout.size);
    }
    // ignore: avoid_print
    print('boyutlar: ${sizes.take(30).join(",")} ... ${sizes.skip(100).take(20).join(",")}');
    expect(sizes.take(10).reduce((a, b) => a + b) < sizes.skip(100).take(10).reduce((a, b) => a + b), isTrue);
  });
}
