import 'package:material_ui/material_ui.dart';

import 'progress.dart';

/// Başarım tanımı. [progress] o anki değeri, [target] hedefi verir.
class AchievementDef {
  final String id, title, description;
  final IconData icon;
  final int target, reward;
  final int Function(Progress p) progress;

  /// Bildirimde görünen üst etiket.
  final String label;
  const AchievementDef(this.id, this.title, this.description, this.icon, this.target, this.reward, this.progress,
      {this.label = 'BAŞARIM'});
}

int _threeStars(Progress p) => p.stars.values.where((s) => s == 3).length;

final achievements = <AchievementDef>[
  AchievementDef('first_match', 'İlk Eşleşme', 'İlk çiftini eşleştir.', Icons.favorite_rounded, 1, 5, (p) => p.matchesTotal),
  AchievementDef('matches_100', 'Yüz Çift', '100 çift eşleştir.', Icons.join_inner_rounded, 100, 20, (p) => p.matchesTotal),
  AchievementDef('matches_1000', 'Bin Çift', '1000 çift eşleştir.', Icons.all_inclusive_rounded, 1000, 80, (p) => p.matchesTotal),
  AchievementDef('combo_5', 'Kombo Ustası', 'Art arda 5 eşleşme yap.', Icons.whatshot_rounded, 5, 25, (p) => p.bestCombo),
  AchievementDef('combo_10', 'Durdurulamaz', 'Art arda 10 eşleşme yap.', Icons.local_fire_department_rounded, 10, 60, (p) => p.bestCombo),
  AchievementDef('levels_10', 'Yola Çıkış', '10 bölüm bitir.', Icons.hiking_rounded, 10, 30, (p) => p.completed),
  AchievementDef('levels_50', 'Gezgin', '50 bölüm bitir.', Icons.explore_rounded, 50, 80, (p) => p.completed),
  AchievementDef('levels_100', 'Usta', '100 bölüm bitir.', Icons.workspace_premium_rounded, 100, 150, (p) => p.completed),
  AchievementDef('stars_10', 'Kusursuz', '10 bölümü 3 yıldızla bitir.', Icons.stars_rounded, 10, 40, _threeStars),
  AchievementDef('stars_50', 'Yıldız Avcısı', '50 bölümü 3 yıldızla bitir.', Icons.auto_awesome_rounded, 50, 120, _threeStars),
  AchievementDef('solo_big', 'Kendi Başına', '100+ taşlı bir tahtayı yardımsız bitir.', Icons.psychology_rounded, 1, 50, (p) => p.flag('solo_big')),
  AchievementDef('speed', 'Şimşek Eller', '40+ taşlı bir tahtayı 1 dakikadan kısa sürede bitir.', Icons.bolt_rounded, 1, 40, (p) => p.flag('speed')),
  AchievementDef('daily_7', 'Haftalık Seri', '7 gün üst üste günlük bulmaca çöz.', Icons.calendar_month_rounded, 7, 50, (p) => p.dailyStreak),
  AchievementDef('daily_30', 'Sadık Dost', '30 günlük bulmaca çöz.', Icons.event_available_rounded, 30, 100, (p) => p.dailyDone.length),
  AchievementDef('powers_10', 'Güç Sahibi', '10 kez güç kullan.', Icons.flash_on_rounded, 10, 20, (p) => p.powersUsed),
  AchievementDef('session_5', 'Tek Oturuşta Beş', 'Uygulamayı kapatmadan 5 tahta bitir.', Icons.timer_rounded, 5, 40, (p) => p.sessionWins),
  AchievementDef('night_owl', 'Gece Kuşu', 'Gece yarısından sonra bir tahta bitir.', Icons.nightlight_round, 1, 15, (p) => p.flag('night_owl')),
];

/// Yeni kazanılan başarımları ekranda göstermek için kuyruk.
final ValueNotifier<List<AchievementDef>> achievementQueue = ValueNotifier([]);

/// Tüm başarımları denetler; yeni açılanların ödülünü verir ve kuyruğa ekler.
void checkAchievements() {
  final p = Progress.instance;
  final fresh = <AchievementDef>[];
  for (final a in achievements) {
    if (p.achievements.contains(a.id)) continue;
    if (a.progress(p) >= a.target) fresh.add(a);
  }
  if (fresh.isEmpty) return;
  p.update((p) {
    for (final a in fresh) {
      p.achievements.add(a.id);
      p.jade += a.reward;
    }
  });
  achievementQueue.value = [...achievementQueue.value, ...fresh];
}

/// Bir tahta bitince özel başarım bayraklarını işaretle.
void noteWin({required int tiles, required double seconds, required bool helped}) {
  final p = Progress.instance;
  p.sessionWins++;
  if (tiles >= 100 && !helped) p.flags.add('solo_big');
  if (tiles >= 40 && seconds < 60) p.flags.add('speed');
  final h = DateTime.now().hour;
  if (h < 5) p.flags.add('night_owl');
  p.save();
  checkAchievements();
}
