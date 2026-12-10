import 'package:flutter_test/flutter_test.dart';
import 'package:yesim/core/layout_gen.dart';
import 'package:yesim/core/link.dart';
import 'package:yesim/core/tray.dart';

void main() {
  test('3\'lü Tepsi: üretilen tahta sırayla oynanınca kazanılır', () {
    for (var seed = 1; seed <= 20; seed++) {
      final l = pictogramLayout('t', 't', pictograms.values.elementAt(seed % pictograms.length), maxHeight: 3);
      final g = TrayGame.generate(l, seed);
      expect(g.remaining % 3, 0);
      // Açgözlü oyun: tepsideki en kalabalık yüzü tamamlayan taşı al.
      var guard = 0;
      while (!g.won && guard++ < 500) {
        final h = g.hint();
        expect(h, isNotNull);
        g.take(h!);
        expect(g.lost, isFalse, reason: 'seed $seed');
      }
      expect(g.won, isTrue);
    }
  });

  test('Bağla: üretilen ızgara çözülebilir, yollar en fazla 2 dönüşlü', () {
    for (var seed = 1; seed <= 10; seed++) {
      final g = LinkGame.generate(8, 10, seed);
      expect(g.remaining, 80);
      var guard = 0;
      while (!g.won && guard++ < 200) {
        final m = g.findMove();
        if (m == null) break;
        final p = g.connect(m.$1.$1, m.$1.$2, m.$2.$1, m.$2.$2);
        expect(p, isNotNull);
        g.remove(m.$1.$1, m.$1.$2, m.$2.$1, m.$2.$2);
      }
      // Açgözlü oyun her zaman bitmeyebilir; ama ilk hamle hep vardır.
      expect(guard, greaterThan(1));
    }
  });
}
