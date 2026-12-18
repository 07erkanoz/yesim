import 'package:material_ui/material_ui.dart';

import 'achievements.dart';
import 'progress.dart';

/// Haftalık etkinlik: her hafta (pazartesiden pazara) tarihten belirlenen tek
/// bir hedef. Çevrimdışıdır; herkes aynı hafta aynı etkinliği görür.
class WeeklyEvent {
  final String id, title, stat;
  final String Function(int n) text;
  final IconData icon;
  final int target;
  const WeeklyEvent(this.id, this.title, this.stat, this.text, this.icon, this.target);
}

const weeklyReward = 150;
const weeklyRewardHints = 2;

final weeklyEvents = <WeeklyEvent>[
  WeeklyEvent('esles', 'Eşleşme Haftası', 'matches', (n) => 'Bu hafta $n çift eşleştir', Icons.join_inner_rounded, 400),
  WeeklyEvent('usta', 'Usta Haftası', 'wins', (n) => 'Bu hafta $n tahta bitir', Icons.flag_rounded, 15),
  WeeklyEvent('kombo', 'Kombo Haftası', 'combo5', (n) => "Bu hafta $n kez 5'li kombo yap", Icons.whatshot_rounded, 8),
  WeeklyEvent('hafiza', 'Hafıza Haftası', 'memoryWins', (n) => 'Bu hafta $n Hafıza tahtası bitir', Icons.psychology_rounded, 4),
  WeeklyEvent('yildiz', 'Yıldız Haftası', 'stars3', (n) => 'Bu hafta $n bölümü 3 yıldızla bitir', Icons.stars_rounded, 6),
];

/// Haftanın pazartesisi (yerel saat).
DateTime weekStart([DateTime? now]) {
  final n = now ?? DateTime.now();
  final d = DateTime(n.year, n.month, n.day);
  return d.subtract(Duration(days: d.weekday - DateTime.monday));
}

String weekKey([DateTime? now]) {
  final s = weekStart(now);
  return '${s.year}-${s.month.toString().padLeft(2, '0')}-${s.day.toString().padLeft(2, '0')}';
}

/// Bu haftanın etkinliği (1970'ten bu yana geçen hafta sayısına göre sırayla).
WeeklyEvent eventThisWeek([DateTime? now]) {
  final s = weekStart(now);
  final weeks = DateTime.utc(s.year, s.month, s.day).difference(DateTime.utc(1970, 1, 5)).inDays ~/ 7;
  return weeklyEvents[weeks % weeklyEvents.length];
}

/// Haftanın bitmesine kalan gün (bugün dahil).
int eventDaysLeft([DateTime? now]) {
  final n = now ?? DateTime.now();
  return DateTime.sunday - n.weekday + 1;
}

void _roll(Progress p) {
  final k = weekKey();
  if (p.eventWeek != k) {
    p.eventWeek = k;
    p.eventProgress = 0;
    p.eventDone = false;
  }
}

int eventValue() {
  final p = Progress.instance;
  _roll(p);
  return p.eventProgress.clamp(0, eventThisWeek().target);
}

/// Etkinlik sayacını artırır; hedef dolunca ödülü verip duyurur.
void eventBump(String stat, [int n = 1]) {
  final p = Progress.instance;
  _roll(p);
  final e = eventThisWeek();
  if (e.stat != stat || p.eventDone) return;
  p.eventProgress += n;
  if (p.eventProgress >= e.target) {
    p.eventDone = true;
    p.jade += weeklyReward;
    p.hints += weeklyRewardHints;
    achievementQueue.value = [
      ...achievementQueue.value,
      AchievementDef('event_${e.id}', '${e.title} tamam!', '+$weeklyRewardHints ipucu', e.icon, 1, weeklyReward, (_) => 1,
          label: 'HAFTALIK ETKİNLİK'),
    ];
  }
  p.save();
}
