import 'package:flutter_test/flutter_test.dart';
import 'package:yesim/state/progress.dart';

void main() {
  test('mod istatistiği JSON gidiş-dönüş ve eski kayıt uyumu', () {
    final s = ModeStats()
      ..played = 7
      ..won = 5
      ..totalSeconds = 600
      ..bestSeconds = 84.5
      ..last = '2026-12-18';
    final back = ModeStats.fromJson(s.toJson());
    expect(back.played, 7);
    expect(back.won, 5);
    expect(back.averageSeconds, 120);
    expect(back.bestSeconds, 84.5);
    expect(back.winRate, closeTo(5 / 7, 1e-9));
    // Eski (boş) kayıt sıfırla açılır.
    final empty = ModeStats.fromJson(const {});
    expect(empty.played, 0);
    expect(empty.winRate, 0);
    expect(empty.averageSeconds, 0);
  });
}
