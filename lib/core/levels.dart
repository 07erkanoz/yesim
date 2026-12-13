import 'dart:math' as math;

import 'game.dart' show SpecialRates;
import 'layout.dart';
import 'layout_gen.dart';
import 'rng.dart';

/// Macera bölümü (durak). Her durak kendi masası ve rengiyle gelir.
class Chapter {
  final int index;
  final String name;
  final String subtitle;
  final int color; // ARGB vurgu rengi
  final int tableTop, tableBottom; // masa renkleri
  const Chapter(this.index, this.name, this.subtitle, this.color, this.tableTop, this.tableBottom);
}

const chapters = [
  Chapter(0, 'Çini Atölyesi', 'İlk taşlar, ilk eşleşmeler', 0xFF2E9A7E, 0xFF14483F, 0xFF061B19),
  Chapter(1, 'Bambu Ormanı', 'Rüzgârın fısıldadığı yol', 0xFF6DBE45, 0xFF1F4A1C, 0xFF09180A),
  Chapter(2, 'Fener Çarşısı', 'Kırmızı fenerler altında', 0xFFE0703A, 0xFF4A1E14, 0xFF190906),
  Chapter(3, 'Gece Bahçesi', 'Ay ışığında sessizlik', 0xFF7E8CE0, 0xFF1C2350, 0xFF080A1C),
  Chapter(4, 'Lale Sarayı', 'Altın kubbeler, çini duvarlar', 0xFFE8B04A, 0xFF4A3A14, 0xFF1A1206),
  Chapter(5, 'Mercan Kıyısı', 'Dalgaların ritmi', 0xFF4FC3D9, 0xFF0F3E4A, 0xFF04151A),
  Chapter(6, 'Kar Tapınağı', 'Beyaz dağların zirvesi', 0xFFB0C4DE, 0xFF2A3A4E, 0xFF0B121B),
  Chapter(7, 'İpek Yolu', 'Kervanlar ve yıldızlar', 0xFFD9A066, 0xFF4A3420, 0xFF1A1008),
  Chapter(8, 'Kiraz Vadisi', 'Pembe çiçek yağmuru', 0xFFF48FB1, 0xFF4A1F33, 0xFF1A0812),
  Chapter(9, 'Bakır Atölye', 'Çekiç sesleri, sıcak ocaklar', 0xFFE07B39, 0xFF472310, 0xFF180A04),
  Chapter(10, 'Sis Gölü', 'Sessiz sularda yansımalar', 0xFF8FB8C8, 0xFF203A44, 0xFF0A1418),
  Chapter(11, 'Altın Kervansaray', 'Yolcuların dinlendiği avlu', 0xFFF2C14E, 0xFF4E3B12, 0xFF1B1405),
  Chapter(12, 'Zümrüt Şelale', 'Yeşilin bin tonu', 0xFF2FBF71, 0xFF0F4429, 0xFF04170D),
  Chapter(13, 'Mor Dağlar', 'Lavanta kokulu yamaçlar', 0xFFB07CE0, 0xFF35204A, 0xFF120A1A),
  Chapter(14, 'Kum Şehri', 'Çölde serinlik', 0xFFE3B77A, 0xFF4D3A22, 0xFF1A130A),
  Chapter(15, 'Yakut Mağara', 'Taşların kalbinde ateş', 0xFFE0415B, 0xFF4A1019, 0xFF190508),
  Chapter(16, 'Bulut Köprüsü', 'Gökyüzüne bir adım', 0xFF9EC9F0, 0xFF27405A, 0xFF0B1520),
  Chapter(17, 'Yeşim Bahçesi', 'Ustaların sessiz avlusu', 0xFF3FB89A, 0xFF124A3D, 0xFF051A15),
  Chapter(18, 'Fırtına Burnu', 'Rüzgâra karşı', 0xFF6F8FA8, 0xFF1F2D3A, 0xFF090E13),
  Chapter(19, 'Ateş Böceği Ormanı', 'Karanlıkta yüz ışık', 0xFFCDE06A, 0xFF2F3A12, 0xFF0F1405),
  Chapter(20, 'Kristal Saray', 'Işığın kırıldığı salonlar', 0xFFA8E6F0, 0xFF234A52, 0xFF0A1A1D),
  Chapter(21, 'Gölge Kalesi', 'Sabır ve dikkat', 0xFF8C7BA8, 0xFF2A2236, 0xFF0D0A12),
  Chapter(22, 'Ejder Vadisi', 'Efsanelerin yurdu', 0xFFD84343, 0xFF3E1015, 0xFF140406),
  Chapter(23, 'Yıldız Rasathanesi', 'Yolun sonu, yeni başlangıç', 0xFFFFD98A, 0xFF1E1A3A, 0xFF070612),
];

const levelsPerChapter = 20;

/// Bir tur: tüm duraklar (480 bölüm). Sonrası Usta Turları.
const levelsPerTour = levelsPerChapter * 24;

Chapter chapterOf(int level) =>
    chapters[((level - 1) ~/ levelsPerChapter) % chapters.length];

/// Durağın taş modeli: duraklar ilerledikçe taşlar değişir.
const _chapterSets = [
  'klasik', // Çini Atölyesi
  'bahce', // Bambu Ormanı
  'altin', // Fener Çarşısı
  'gokyuzu', // Gece Bahçesi
  'botanik', // Lale Sarayı
  'deniz', // Mercan Kıyısı
  'lavanta', // Kar Tapınağı
  'ziyafet', // İpek Yolu
  'bahce', // Kiraz Vadisi
  'altin', // Bakır Atölye
  'deniz', // Sis Gölü
  'klasik', // Altın Kervansaray
  'botanik', // Zümrüt Şelale
  'lavanta', // Mor Dağlar
  'mercan', // Kum Şehri
  'obsidyen', // Yakut Mağara
  'gokyuzu', // Bulut Köprüsü
  'klasik', // Yeşim Bahçesi
  'deniz', // Fırtına Burnu
  'bahce', // Ateş Böceği Ormanı
  'gece', // Kristal Saray
  'obsidyen', // Gölge Kalesi
  'altin', // Ejder Vadisi
  'gokyuzu', // Yıldız Rasathanesi
];

String chapterTileSet(int level) => _chapterSets[((level - 1) ~/ levelsPerChapter) % _chapterSets.length];

/// Masa sahnesi: renkler + desen. Her 5 bölümde ton ve desen değişir.
class SceneSpec {
  final int top, bottom, accent, pattern;
  const SceneSpec(this.top, this.bottom, this.accent, this.pattern);
}

const scenePatterns = 6;

int sceneStage(int level) => ((level - 1) % levelsPerChapter) ~/ 5;

SceneSpec sceneFor(int level) {
  final ch = chapterOf(level);
  final variant = sceneStage(level);
  int shift(int argb, double deg, double light) {
    final c = argb;
    final r = (c >> 16) & 0xFF, g = (c >> 8) & 0xFF, b = c & 0xFF;
    // RGB → HSL (basit), tonu kaydır
    final rf = r / 255, gf = g / 255, bf = b / 255;
    final mx = math.max(rf, math.max(gf, bf)), mn = math.min(rf, math.min(gf, bf));
    var h = 0.0, sat = 0.0;
    final l = (mx + mn) / 2;
    final d = mx - mn;
    if (d > 0) {
      sat = l > 0.5 ? d / (2 - mx - mn) : d / (mx + mn);
      if (mx == rf) {
        h = ((gf - bf) / d) % 6;
      } else if (mx == gf) {
        h = (bf - rf) / d + 2;
      } else {
        h = (rf - gf) / d + 4;
      }
      h *= 60;
    }
    h = (h + deg) % 360;
    final l2 = (l + light).clamp(0.0, 1.0);
    final cc = (1 - (2 * l2 - 1).abs()) * sat;
    final x = cc * (1 - ((h / 60) % 2 - 1).abs());
    final m = l2 - cc / 2;
    final (r1, g1, b1) = h < 60
        ? (cc, x, 0.0)
        : h < 120
            ? (x, cc, 0.0)
            : h < 180
                ? (0.0, cc, x)
                : h < 240
                    ? (0.0, x, cc)
                    : h < 300
                        ? (x, 0.0, cc)
                        : (cc, 0.0, x);
    int to(double v) => ((v + m) * 255).round().clamp(0, 255);
    return 0xFF000000 | (to(r1) << 16) | (to(g1) << 8) | to(b1);
  }

  final deg = [0.0, 18.0, -16.0, 32.0][variant];
  final light = [0.0, 0.03, -0.02, 0.05][variant];
  return SceneSpec(
    shift(ch.tableTop, deg, light),
    shift(ch.tableBottom, deg, 0),
    shift(ch.color, deg, 0),
    (ch.index + variant) % scenePatterns,
  );
}

/// 1 = ilk tur, 2+ = Usta Turu.
int tourOf(int level) => (level - 1) ~/ levelsPerTour + 1;

/// Durak adı; Usta Turlarında tur numarası eklenir.
String chapterTitle(int level) {
  final t = tourOf(level);
  final name = chapterOf(level).name;
  return t > 1 ? '$name · Usta $t' : name;
}

/// Bir bölümün tüm tanımı; seviye numarasından deterministik üretilir.
/// Bölüm türleri: her biri farklı bir oyun hissi verir.
enum LevelType { normal, treasure, timed, iceStorm, mysteryNight, boss, lockKey }

extension LevelTypeInfo on LevelType {
  String get title => switch (this) {
        LevelType.normal => '',
        LevelType.treasure => 'Hazine Bölümü',
        LevelType.timed => 'Zamana Karşı',
        LevelType.iceStorm => 'Buz Fırtınası',
        LevelType.mysteryNight => 'Gizem Gecesi',
        LevelType.boss => 'Usta Bölümü',
        LevelType.lockKey => 'Kilitli Hazine',
      };

  String get description => switch (this) {
        LevelType.normal => '',
        LevelType.treasure => 'Altın taşlar her yerde: her biri yeşim getirir!',
        LevelType.timed => 'Kum saati akıyor: süre bitmeden tahtayı temizle.',
        LevelType.iceStorm => 'Taşların çoğu donmuş: komşularını kaldırarak buzları kır.',
        LevelType.mysteryNight => 'Yüzü kapalı taşlar çok: sabırla aç, akılda tut.',
        LevelType.boss => 'Durağın son ve en büyük tahtası. Kupa seni bekliyor!',
        LevelType.lockKey => 'Anahtarlı çifti bul: eşleşince bütün kilitler açılır.',
      };
}

class LevelSpec {
  final int number;
  final Layout layout;
  final int distinctGroups;
  final int seed;

  /// 3 yıldız için süre sınırı (saniye).
  final int parSeconds;
  final SpecialRates rates;
  final LevelType type;

  /// Zamana Karşı bölümlerde süre sınırı (saniye).
  final int? timeLimit;

  /// Zorluk katsayısı (0.0 kolay .. 1.0 zor).
  final double difficulty;
  const LevelSpec(this.number, this.layout, this.distinctGroups, this.seed, this.parSeconds, this.rates,
      {this.type = LevelType.normal, this.timeLimit, this.difficulty = 0.35});

  Chapter get chapter => chapterOf(number);
  bool get isChestLevel => number % 5 == 0;

  /// Altın taşlarla dolu hazine bölümü.
  bool get isTreasure => type == LevelType.treasure;

  /// Durağın son bölümü (kutlama).
  bool get isChapterFinal => number % levelsPerChapter == 0;
}

final Map<int, LevelSpec> _cache = {};


LevelSpec levelSpec(int n) => _cache[n] ??= _build(n);

/// Durak temalarına göre biçim havuzları ('p:' ile başlayanlar resimli).
const _themePools = [
  ['kare', 'elmas', 'p:kalp', 'p:kubbe', 'p:ev', 'oval', 'p:kale2'], // çini
  ['agac', 'p:agac2', 'lale', 'p:mantar', 'p:kelebek', 'kelebek'], // orman
  ['fener', 'p:fener2', 'kubbe', 'p:kale2', 'p:tac', 'kale'], // çarşı
  ['hilal', 'yildiz', 'p:kumsaati2', 'p:kedi', 'kubbe', 'kus'], // gece
  ['lale', 'p:lale', 'p:tac', 'p:kubbe', 'p:kupa', 'yurek'], // saray
  ['balik', 'p:balik2', 'p:dalga', 'halka', 'kelebek', 'kus'], // deniz
  ['kum_saati', 'p:zigurat', 'kale', 'elmas', 'p:kupa', 'hac'], // dağ
  ['kemer', 'p:ev', 'p:kedi', 'agac', 'p:kalp', 'yildiz'], // yol
];

LevelType _typeOf(int n) {
  if (n % levelsPerChapter == 0) return LevelType.boss;
  if (n % 10 == 0) return LevelType.treasure;
  if (n >= 25 && n % 7 == 3) return LevelType.timed;
  if (n >= 45 && n % 11 == 5) return LevelType.iceStorm;
  if (n >= 30 && n % 13 == 8) return LevelType.mysteryNight;
  if (n >= 33 && n % 9 == 6) return LevelType.lockKey;
  return LevelType.normal;
}

LevelSpec _build(int n) {
  final r = Rng(n * 7919 + 17);
  // Zorluk 300 bölüme yayılır; Usta Turlarında baştan en üst düzeye yakın.
  // Her 5. bölüm biraz daha kolay "nefes" bölümü.
  var d = tourOf(n) > 1 ? 0.85 + math.min(0.15, (tourOf(n) - 2) * 0.05) : math.min(1.0, (n - 1) / 300.0);
  if (n % 5 == 4) d *= 0.75;
  final type = _typeOf(n);
  final boss = type == LevelType.boss;
  final chIdx = (n - 1) ~/ levelsPerChapter;
  final pool = _themePools[chIdx % _themePools.length];
  Layout lay;
  if (n <= 3) {
    lay = generateLayout(
      'seviye_$n',
      'Bölüm $n',
      GenParams(
        cols: 4,
        rows: 4 + (n > 1 ? 1 : 0),
        layers: n == 1 ? 2 : 3,
        shape: n == 3 ? 'elmas' : 'oval',
        shrink: 0.14,
        offsetChance: 1.0,
        seed: n,
      ),
    );
  } else {
    // Havuzda sırayla dön: art arda iki bölüm aynı biçimi almaz.
    var pick = pool[(n + chIdx * 2) % pool.length];
    if (boss && pick.startsWith('p:')) {
      pick = pool.firstWhere((e) => !e.startsWith('p:'), orElse: () => 'oval');
    }
    if (pick.startsWith('p:')) {
      final key = pick.substring(2);
      lay = pictogramLayout(
        'seviye_$n',
        pictogramNames[key] ?? 'Bölüm $n',
        pictograms[key]!,
        maxHeight: (2 + d * 3.5).round().clamp(2, 5),
        cap: true,
        stagger: true,
      );
    } else {
      // Vita tarzı: ekranı yatayda/dikeyde duvardan duvara boğmayan kompakt taban
      // (4..6 sütun × 5..7 satır), yüksekliği üst üste yarım kaydırmalı katmanlarla kurar.
      final cols = boss ? 6 : (4 + d * 2.1 + r.nextDouble() * 0.6).floor().clamp(4, 6);
      final rows = boss ? 7 : (cols + 1 + r.nextInt(2)).clamp(5, 7);
      final layers = boss
          ? (5 + d * 2).round().clamp(5, 7)
          : (3 + d * 3.2 + r.nextDouble() * 0.7).floor().clamp(3, 6);
      lay = generateLayout(
        'seviye_$n',
        'Bölüm $n',
        GenParams(
          cols: cols,
          rows: rows,
          layers: layers,
          shape: pick == 'kare' ? 'oval' : pick,
          shrink: 0.10 + r.nextDouble() * 0.08,
          offsetChance: 0.95,
          seed: n * 31 + 7,
        ),
      );
    }
    // Zorluğa göre hedef taş sayısı: genişleyerek değil, katman derinliğiyle büyüt.
    final minTiles = boss
        ? math.max(64, (44 + d * 76).round())
        : (18 + d * 86).round();
    if (lay.size < minTiles) {
      final procs = [for (final e in pool) if (!e.startsWith('p:') && e != 'kare') e, 'oval', 'elmas'];
      Layout? best;
      for (var k = 0; k < procs.length * 3 && (best == null || best.size < minTiles); k++) {
        final cols = (4 + d * 2.2 + (k ~/ procs.length) * 0.5).round().clamp(4, 6);
        final cand = generateLayout(
          'seviye_$n',
          'Bölüm $n',
          GenParams(
            cols: cols,
            rows: (cols + 1).clamp(5, 7),
            layers: (3 + d * 3.5).round().clamp(3, 7) + (k ~/ procs.length),
            shape: procs[(n + k) % procs.length],
            shrink: 0.09,
            offsetChance: 0.95,
            seed: n * 31 + k,
          ),
        );
        if (best == null || cand.size > best.size) best = cand;
      }
      lay = best!;
    }
  }
  final groups = (3 + (n * 0.6).floor() + (d * 20).floor() + (boss ? 6 : 0)).clamp(3, 40);
  final par = (lay.size * (3.0 + d * 1.5)).round() + 20;
  final treasure = type == LevelType.treasure;
  final rates = SpecialRates(
    gold: treasure ? 0.42 : (boss ? 0.08 : (n >= 6 ? 0.05 : 0)),
    gift: n >= 4 ? (treasure || boss ? 0.06 : 0.035) : 0,
    mystery: type == LevelType.mysteryNight
        ? 0.32
        : (n >= 16 && !treasure ? math.min(0.16, 0.05 + (n - 16) * 0.001) : 0),
    lock: type == LevelType.lockKey ? 0.22 : 0,
    ice: type == LevelType.iceStorm
        ? 0.26
        : (n >= 41 && !treasure ? math.min(0.14, 0.05 + (n - 41) * 0.0006) : 0),
  );
  return LevelSpec(n, lay, math.min(groups, lay.size ~/ 2), n * 104729 + 3, par, rates,
      type: type, timeLimit: type == LevelType.timed ? (par * 1.3).round() : null, difficulty: d);
}

/// Seviye ilerledikçe açılan özellikler ve ödüller.
class Unlock {
  final int level;
  final String id;
  final String title;
  final String description;
  const Unlock(this.level, this.id, this.title, this.description);
}

const unlocks = [
  Unlock(2, 'hint', 'İpucu', 'Takıldığında ışık yolu gösterir.'),
  Unlock(3, 'power_lightning', 'Yıldırım Gücü', 'Şimşek doğru bir çifti yok eder. 2 tane hediye!'),
  Unlock(3, 'wheel', 'Şans Çarkı', 'Her gün bir kez çevir, sürpriz ödül kazan!'),
  Unlock(4, 'shuffle', 'Karıştır', 'Kalan taşları çözülebilir biçimde yeniden dağıtır.'),
  Unlock(5, 'talents', 'Yetenekler', 'Yeşimlerinle kalıcı yetenekler geliştir.'),
  Unlock(6, 'freeplay', 'Serbest Oyun', 'Dilediğin tahtayı ve taş setini seç.'),
  Unlock(7, 'power_lantern', 'Fener Gücü', 'Eşleşebilen tüm çiftleri renk renk aydınlatır. 2 tane hediye!'),
  Unlock(9, 'daily', 'Günlük Bulmaca', 'Her gün yeni bir tahta, takvim ve seri ödülleri.'),
  Unlock(10, 'power_hourglass', 'Kum Saati Gücü', 'Süreyi 30 saniye durdurur. 2 tane hediye!'),
  Unlock(18, 'power_dragon', 'Ejder Nefesi', 'Ateş dalgası 3 çifti birden yakar. 2 tane hediye!'),
  Unlock(8, 'set_botanik', 'Botanik Taş Seti', 'Çiçek ve yaprak motifli taşlar.'),
  Unlock(12, 'theme_gece', 'Gece Masası', 'Lacivert, yıldızlı masa teması.'),
  Unlock(15, 'race', 'Yarış', 'Aynı tahtada arkadaşlarınla yarış.'),
  Unlock(20, 'set_gece', 'Gece Taşları', 'Koyu, altın kakmalı taş seti.'),
  Unlock(25, 'set_kontrast', 'Büyük Kontrast', 'İri, net, okunaklı semboller.'),
  Unlock(30, 'theme_lale', 'Lale Masası', 'Altın ve kırmızı saray teması.'),
  Unlock(40, 'set_altin', 'Altın Seri', 'Sırlı altın kenarlı usta taşları.'),
  Unlock(60, 'set_mercan', 'Mercan Taşları', 'Deniz mavisi gövde, mercan semboller.'),
  Unlock(90, 'set_lavanta', 'Lavanta Taşları', 'Lila gövde, yumuşak pastel semboller.'),
  Unlock(140, 'set_obsidyen', 'Obsidyen Seri', 'Siyah volkan taşı, altın ve yakut kakma.'),
];
