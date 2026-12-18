import 'package:flutter_test/flutter_test.dart';
import 'package:yesim/state/events.dart';
import 'package:yesim/state/progress.dart';

void main() {
  test('hafta başı, kalan gün ve haftalık sıra', () {
    final wed = DateTime(2026, 12, 16); // çarşamba
    expect(weekStart(wed), DateTime(2026, 12, 14));
    expect(weekKey(DateTime(2026, 12, 20)), '2026-12-14'); // pazar aynı hafta
    expect(weekKey(DateTime(2026, 12, 21)), '2026-12-21'); // pazartesi yeni hafta
    expect(eventDaysLeft(wed), 5);
    expect(eventDaysLeft(DateTime(2026, 12, 20)), 1);
    // Ardışık haftalar farklı etkinlik, hafta içi aynı.
    expect(eventThisWeek(DateTime(2026, 12, 14)).id, eventThisWeek(DateTime(2026, 12, 20)).id);
    expect(eventThisWeek(DateTime(2026, 12, 14)).id, isNot(eventThisWeek(DateTime(2026, 12, 21)).id));
  });

  test('etkinlik sayacı yalnız kendi hedefini sayar, ödülü bir kez verir, hafta değişince sıfırlanır', () {
    final p = Progress.instance..noSave = true;
    final e = eventThisWeek();
    p
      ..eventWeek = weekKey()
      ..eventProgress = 0
      ..eventDone = false;
    final other = weeklyEvents.firstWhere((x) => x.stat != e.stat);
    eventBump(other.stat, 999);
    expect(eventValue(), 0);
    final jade0 = p.jade, hints0 = p.hints;
    eventBump(e.stat, e.target);
    expect(p.eventDone, isTrue);
    expect(p.jade, jade0 + weeklyReward);
    expect(p.hints, hints0 + weeklyRewardHints);
    eventBump(e.stat, e.target);
    expect(p.jade, jade0 + weeklyReward, reason: 'ödül bir kez');
    p.eventWeek = '2000-01-03';
    expect(eventValue(), 0);
    expect(p.eventDone, isFalse);
  });
}
