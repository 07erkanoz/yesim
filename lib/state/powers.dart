import 'package:material_ui/material_ui.dart';

/// Oyun içinde tek dokunuşla kullanılan güçler.
class PowerDef {
  final String id, name, description;
  final IconData icon;
  final Color color;
  final int unlockLevel, price;
  const PowerDef(this.id, this.name, this.description, this.icon, this.color, this.unlockLevel, this.price);
}

const powers = [
  PowerDef('lightning', 'Yıldırım', 'Gökten inen şimşek doğru bir çifti yok eder.', Icons.bolt_rounded,
      Color(0xFFC9932A), 3, 35),
  PowerDef('lantern', 'Fener', '8 saniye boyunca eşleşebilen tüm çiftler kendi renginde parlar.',
      Icons.light_rounded, Color(0xFFC2562E), 7, 25),
  PowerDef('hourglass', 'Kum Saati', 'Süreyi 30 saniye durdurur.', Icons.hourglass_top_rounded,
      Color(0xFF2B6A8C), 10, 25),
  PowerDef('dragon', 'Ejder Nefesi', 'Ateş dalgası tahtayı süpürür, 3 çift yanıp gider.',
      Icons.local_fire_department_rounded, Color(0xFFB3362C), 18, 80),
];

PowerDef powerById(String id) => powers.firstWhere((p) => p.id == id);

/// Kalıcı yetenekler (3 seviye).
class TalentDef {
  final String id, name;
  final List<String> levels; // her seviyenin açıklaması
  final IconData icon;
  final Color color;
  final List<int> cost; // seviye başına yeşim
  const TalentDef(this.id, this.name, this.levels, this.icon, this.color, this.cost);
}

const talents = [
  TalentDef('combo', 'Kombo Ustası', ['Kombo süresi +0,8 sn', 'Kombo süresi +1,6 sn', 'Kombo süresi +2,4 sn'],
      Icons.whatshot_rounded, Color(0xFFB3362C), [60, 140, 260]),
  TalentDef('jade', 'Yeşim Avcısı', ['Bölüm ödülü +%20', 'Bölüm ödülü +%40', 'Bölüm ödülü +%60'],
      Icons.diamond_rounded, Color(0xFF1F7A63), [80, 180, 320]),
  TalentDef('calm', 'Sakin Zihin', ['3 yıldız süresi +%10', '3 yıldız süresi +%20', '3 yıldız süresi +%30'],
      Icons.self_improvement_rounded, Color(0xFF2B4C8C), [50, 120, 220]),
  TalentDef('chest', 'Sandık Bilgesi', ['Sandıktan +1 güç', 'Sandıktan +2 güç', 'Sandıktan +3 güç'],
      Icons.redeem_rounded, Color(0xFFB8862E), [70, 160, 300]),
  TalentDef('light', 'İlk Işık', ['Her bölümde 1 bedava ipucu', 'Her bölümde 2 bedava ipucu', 'Her bölümde 3 bedava ipucu'],
      Icons.wb_sunny_rounded, Color(0xFFC9932A), [90, 200, 340]),
];

TalentDef talentById(String id) => talents.firstWhere((t) => t.id == id);
