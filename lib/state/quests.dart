import 'package:material_ui/material_ui.dart';

import '../core/rng.dart';
import 'achievements.dart';
import 'events.dart';
import 'progress.dart';

/// Günlük görev türü; [targets] arasından günün hedefi seçilir.
class QuestKind {
  final String stat;
  final String Function(int n) text;
  final IconData icon;
  final List<int> targets;
  final int rewardPer; // hedef başına yeşim
  const QuestKind(this.stat, this.text, this.icon, this.targets, this.rewardPer);
}

final questKinds = <QuestKind>[
  QuestKind('wins', (n) => '$n tahta bitir', Icons.flag_rounded, [2, 3, 4], 12),
  QuestKind('matches', (n) => '$n çift eşleştir', Icons.join_inner_rounded, [40, 70, 100], 0),
  QuestKind('gold', (n) => '$n altın taş topla', Icons.paid_rounded, [4, 8, 12], 4),
  QuestKind('gifts', (n) => '$n hediyeli taş aç', Icons.card_giftcard_rounded, [1, 2, 3], 12),
  QuestKind('combo5', (n) => n == 1 ? "5'li kombo yap" : "$n kez 5'li kombo yap", Icons.whatshot_rounded, [1, 2], 20),
  QuestKind('stars3', (n) => '$n bölümü 3 yıldızla bitir', Icons.stars_rounded, [1, 2], 18),
  QuestKind('powers', (n) => '$n kez güç kullan', Icons.flash_on_rounded, [1, 2, 3], 10),
  QuestKind('ice', (n) => '$n buz kır', Icons.ac_unit_rounded, [3, 6], 5),
];

class Quest {
  final QuestKind kind;
  final int target, reward;
  const Quest(this.kind, this.target, this.reward);
  String get text => kind.text(target);
}

String _today() {
  final n = DateTime.now();
  return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
}

/// Bugünün 3 görevi (tarihten deterministik).
List<Quest> questsToday() {
  final n = DateTime.now();
  final r = Rng(n.year * 1000 + n.month * 40 + n.day);
  final kinds = List.of(questKinds);
  final p = Progress.instance;
  // Buz henüz açılmadıysa buz görevi gelmesin.
  if (p.completed < 41) kinds.removeWhere((k) => k.stat == 'ice');
  if (!p.isUnlocked('power_lightning')) kinds.removeWhere((k) => k.stat == 'powers');
  r.shuffle(kinds);
  return [
    for (final k in kinds.take(3))
      () {
        final t = k.targets[r.nextInt(k.targets.length)];
        final reward = k.stat == 'matches' ? 15 + t ~/ 4 : 10 + k.rewardPer * t;
        return Quest(k, t, reward);
      }(),
  ];
}

/// Görev sayacını artırır; biten görevin ödülünü verir ve duyurur.
void questBump(String stat, [int n = 1]) {
  eventBump(stat, n);
  final p = Progress.instance;
  final today = _today();
  if (p.questDay != today) {
    p.questDay = today;
    p.questProgress.clear();
    p.questDone.clear();
    p.questBonus = false;
  }
  final quests = questsToday();
  if (!quests.any((q) => q.kind.stat == stat)) return;
  p.questProgress[stat] = (p.questProgress[stat] ?? 0) + n;
  final fresh = <AchievementDef>[];
  for (var i = 0; i < quests.length; i++) {
    final q = quests[i];
    if (p.questDone.contains(i)) continue;
    if ((p.questProgress[q.kind.stat] ?? 0) >= q.target) {
      p.questDone.add(i);
      p.jade += q.reward;
      fresh.add(AchievementDef('quest_$i', 'Görev tamam!', q.text, q.kind.icon, 1, q.reward, (_) => 1, label: 'GÜNLÜK GÖREV'));
    }
  }
  if (fresh.isNotEmpty && p.questDone.length == 3 && !p.questBonus) {
    p.questBonus = true;
    p.jade += 60;
    p.hints += 1;
    p.powerCounts['lightning'] = p.power('lightning') + 1;
    fresh.add(AchievementDef('quest_bonus', 'Günün sandığı!', 'Üç görevin hepsi tamam: +1 ipucu, +1 yıldırım',
        Icons.redeem_rounded, 1, 60, (_) => 1, label: 'BONUS'));
  }
  p.save();
  if (fresh.isNotEmpty) achievementQueue.value = [...achievementQueue.value, ...fresh];
}

int questValue(Quest q) {
  final p = Progress.instance;
  if (p.questDay != _today()) return 0;
  return (p.questProgress[q.kind.stat] ?? 0).clamp(0, q.target);
}
