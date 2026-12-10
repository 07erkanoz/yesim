import 'package:yesim/core/game.dart';
import 'package:yesim/core/levels.dart';

void main() {
  var bad = 0;
  for (var n = 1; n <= 60; n++) {
    final s = levelSpec(n);
    final g = Game.newGame(s.layout, s.seed, distinctGroups: s.distinctGroups);
    final count = <int, int>{};
    for (final f in g.board.faces) {
      count[f] = (count[f] ?? 0) + 1;
    }
    if (count.values.any((c) => c.isOdd)) bad++;
    if (n == 4) print('Bölüm 4 yüzleri (yüz: adet): $count');
  }
  print('tek sayıda yüz içeren bölüm: $bad');
}
