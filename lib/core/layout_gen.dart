import 'dart:math' as math;

import 'layout.dart';

/// Simetrik biçim işlevleri: normalize koordinat (u: -1..1 yatay, v: -1..1
/// dikey) için hücre biçimin içinde mi? Hepsi |u| kullanır, ayna simetriktir.
typedef ShapeFn = bool Function(double u, double v);

final Map<String, ShapeFn> shapes = {
  'kare': (u, v) => true,
  'elmas': (u, v) => u.abs() + v.abs() <= 1.2,
  'oval': (u, v) => u * u + v * v <= 1.15,
  'hac': (u, v) => u.abs() < 0.42 || v.abs() < 0.36,
  'kum_saati': (u, v) => u.abs() <= 0.25 + 0.85 * v.abs(),
  'kelebek': (u, v) => v.abs() <= 0.3 + 0.8 * u.abs(),
  'halka': (u, v) => u * u + v * v <= 1.15 && u * u + v * v >= 0.18,
  'kemer': (u, v) => v < 0.25 || u.abs() > 0.45,
  'yurek': (u, v) {
    final x = u * 1.15, y = -v * 1.2 + 0.25;
    final a = x * x + y * y - 1;
    return a * a * a - x * x * y * y * y <= 0;
  },
  'agac': (u, v) => (v < 0.55 && u.abs() <= (v + 1) * 0.55) || (v >= 0.55 && u.abs() < 0.3),
  'kale': (u, v) => v > -0.55 || (u.abs() < 0.25 || u.abs() > 0.7),
  'lale': (u, v) {
    // Lale: üstte üç taç yaprağı, ortada gövde
    if (v > 0.35) return u.abs() < 0.22;
    if (v < -0.55) return u.abs() < 0.2 || (u.abs() > 0.45 && u.abs() < 0.85);
    return u * u / 0.75 + (v + 0.1) * (v + 0.1) / 0.45 <= 1;
  },
  'kubbe': (u, v) => v >= 0 ? u.abs() <= 0.95 : (u * u + (v * 1.1) * (v * 1.1) <= 1.0 || (v < -0.85 && u.abs() < 0.12)),
  'hilal': (u, v) {
    final a = u * u + v * v <= 1.0;
    final b = (u - 0.0) * (u - 0.0) + (v + 0.45) * (v + 0.45) <= 0.62;
    return a && !b;
  },
  'balik': (u, v) {
    final body = (u.abs() * 0.9) + v * v * 0.0 <= 0.9 && (v + 0.15).abs() <= 0.75 - u.abs() * 0.15;
    final tail = v > 0.55 && u.abs() <= (v - 0.4) * 1.4;
    return (body && v < 0.6) || tail;
  },
  'kus': (u, v) => (v.abs() <= 0.18 + u.abs() * 0.25 && u.abs() < 0.95) || (u.abs() < 0.28 && v > -0.75 && v < 0.85),
  'fener': (u, v) => (v.abs() < 0.7 && u * u / 0.8 + v * v / 0.6 <= 1) || (u.abs() < 0.3 && v.abs() < 0.95),
  'yildiz': (u, v) {
    final r = math.sqrt(u * u + v * v);
    final a = math.atan2(v, u.abs());
    return r <= 0.6 + 0.5 * math.cos(a * 5).abs();
  },
};

class GenParams {
  final int cols, rows, layers;
  final String shape;

  /// Katman başına küçülme (0..0.4).
  final double shrink;

  /// Üst katmanların yarım taş kaydırmalı olma olasılığı.
  final double offsetChance;
  final int seed;
  final int maxTiles;

  const GenParams({
    required this.cols,
    required this.rows,
    required this.layers,
    required this.shape,
    this.shrink = 0.2,
    this.offsetChance = 0.3,
    this.seed = 1,
    this.maxTiles = 144,
  });
}

/// Prosedürel, simetrik, her zaman çift sayılı, okunaklı piramit dizilim üretir.
Layout generateLayout(String id, String name, GenParams p) {
  final f = shapes[p.shape] ?? shapes['kare']!;
  final layers = <List<Slot>>[];
  final cx = p.cols - 1.0, cy = p.rows - 1.0; // yarım birim değil, hücre merkezleri
  final maxLayers = p.layers.clamp(1, 4);

  bool covered(List<Slot> below, double qx, double qy) {
    for (final b in below) {
      if (qx >= b.x && qx < b.x + 2 && qy >= b.y && qy < b.y + 2) return true;
    }
    return false;
  }

  int supportCount(List<Slot> below, int x, int y) {
    var cnt = 0;
    if (covered(below, x + 0.5, y + 0.5)) cnt++;
    if (covered(below, x + 1.5, y + 0.5)) cnt++;
    if (covered(below, x + 0.5, y + 1.5)) cnt++;
    if (covered(below, x + 1.5, y + 1.5)) cnt++;
    return cnt;
  }

  // Gerçek piramit basamağı: çift katmanlar (0, 2) tam ızgarada (0, 0),
  // tek katmanlar (1, 3) yarım taş çapraz içeride (+1, +1) durur ve her üst katman
  // dört kenardan da yarım taş içeri çekilir. Böylece üst kısımda yığılma olmaz
  // ve alttaki taşların yüzü her yönden net okunur.
  for (var z = 0; z < maxLayers; z++) {
    final scale = 1 - z * (p.shrink * 0.75);
    if (scale <= 0.25) break;
    final odd = z.isOdd;
    final ox = odd ? 1 : 0;
    final oy = odd ? 1 : 0;
    final margin = z ~/ 2;
    final nc = ox == 1 ? p.cols - 1 : p.cols;
    final nr = oy == 1 ? p.rows - 1 : p.rows;
    if (nc - 2 * margin <= 0 || nr - 2 * margin <= 0) break;
    final layer = <Slot>[];
    for (var r = margin; r < nr - margin; r++) {
      for (var c = margin; c < nc - margin; c++) {
        final x = c * 2 + ox, y = r * 2 + oy;
        final u = ((x / 2) - cx / 2) / (p.cols / 2) / scale;
        final v = ((y / 2) - cy / 2) / (p.rows / 2) / scale;
        if (!f(u, v)) continue;
        if (z > 0) {
          final below = layers[z - 1];
          // En az 3 çeyrek alttaki katmana basmalı; kenardan sarkan ya da alttaki
          // taşı tamamen kapatan düz yığın oluşmaz.
          if (supportCount(below, x, y) < 3) continue;
        }
        layer.add(Slot(x, y, z));
      }
    }
    if (layer.isEmpty) break;
    layers.add(layer);
  }

  var all = [for (final l in layers) ...l];
  // Üst sınırı aşarsa üst katmanları at.
  while (all.length > p.maxTiles && layers.length > 1) {
    layers.removeLast();
    all = [for (final l in layers) ...l];
  }
  // Tek sayıysa eksen üzerindeki en üst, üstü boş bir taşı çıkar.
  if (all.length.isOdd) {
    final axisX = p.cols - 1; // ayna ekseni (yarım birim)
    Slot? pick;
    for (final l in layers.reversed) {
      for (final s in l) {
        if (s.x != axisX) continue;
        final blocked = all.any((o) => o.z == s.z + 1 && (o.x - s.x).abs() < 2 && (o.y - s.y).abs() < 2);
        if (!blocked) {
          pick = s;
          break;
        }
      }
      if (pick != null) break;
    }
    pick ??= all.lastWhere(
      (s) => !all.any((o) => o.z == s.z + 1 && (o.x - s.x).abs() < 2 && (o.y - s.y).abs() < 2),
      orElse: () => all.last,
    );
    all.remove(pick);
  }
  return Layout(id: id, name: name, slots: all);
}

/// Resimli tahtalar: '.' boş, '#' tek taş, '2'..'5' o hücredeki yığın yüksekliği.
/// Satırlar yukarıdan aşağıya; her karakter bir taş hücresi.
const pictograms = <String, List<String>>{
  'kalp': [
    '.##..##.',
    '########',
    '#2####2#',
    '##2332##',
    '.##33##.',
    '..####..',
    '...##...',
  ],
  'lale': [
    '.#.#.#.',
    '.#####.',
    '##222##',
    '.#232#.',
    '..222..',
    '...#...',
    '##.#.##',
    '.#####.',
    '...#...',
  ],
  'kedi': [
    '#......#',
    '##....##',
    '########',
    '#2#22#2#',
    '#222222#',
    '##2##2##',
    '.######.',
    '..####..',
  ],
  'kubbe': [
    '#..##..#',
    '#.####.#',
    '#.#22#.#',
    '##2332##',
    '##2222##',
    '########',
    '########',
    '#.#..#.#',
  ],
  'kelebek': [
    '##....##',
    '###..###',
    '#22##22#',
    '#2#22#2#',
    '.##22##.',
    '#2#22#2#',
    '##.##.##',
    '#..##..#',
  ],
  'agac2': [
    '...##...',
    '..####..',
    '.##22##.',
    '##2332##',
    '.##22##.',
    '..####..',
    '...##...',
    '...##...',
    '..####..',
  ],
  'ev': [
    '...##...',
    '..####..',
    '.##22##.',
    '########',
    '#2#22#2#',
    '#2#22#2#',
    '########',
  ],
  'tac': [
    '#..##..#',
    '##.##.##',
    '#2#22#2#',
    '########',
    '#222222#',
    '########',
  ],
  'mantar': [
    '..####..',
    '.##22##.',
    '##2332##',
    '########',
    '...##...',
    '...##...',
    '..####..',
  ],
  'kupa': [
    '########',
    '#222222#',
    '#233332#',
    '.#2222#.',
    '..####..',
    '...##...',
    '...##...',
    '.######.',
  ],
  'kale2': [
    '#.#..#.#',
    '########',
    '#2####2#',
    '#2#22#2#',
    '#2####2#',
    '########',
    '##.##.##',
  ],
  'fener2': [
    '...##...',
    '..####..',
    '.#2222#.',
    '.#2332#.',
    '.#2332#.',
    '.#2222#.',
    '..####..',
    '...##...',
  ],
  'kumsaati2': [
    '########',
    '.#2222#.',
    '..#22#..',
    '...##...',
    '..#22#..',
    '.#2222#.',
    '########',
  ],
  'zigurat': [
    '...##...',
    '..#22#..',
    '.#2332#.',
    '#234432#',
    '########',
    '#2#..#2#',
  ],
  'balik2': [
    '..##....',
    '.####..#',
    '##22##.#',
    '#2332###',
    '##22##.#',
    '.####..#',
    '..##....',
  ],
  'dalga': [
    '##....##',
    '.##..##.',
    '..####..',
    '##.##.##',
    '.##22##.',
    '..####..',
    '##....##',
  ],
};

const pictogramNames = {
  'kalp': 'Kalp', 'lale': 'Lale', 'kedi': 'Kedi', 'kubbe': 'Kubbe', 'kelebek': 'Kelebek',
  'agac2': 'Ağaç', 'ev': 'Ev', 'tac': 'Taç', 'mantar': 'Mantar', 'kupa': 'Kupa', 'kale2': 'Kale',
  'fener2': 'Fener', 'kumsaati2': 'Kum Saati', 'zigurat': 'Zigurat', 'balik2': 'Balık', 'dalga': 'Dalga',
};

/// Resimli dizilim: her hücrede yükseklik kadar üst üste taş. [maxHeight]
/// kolay bölümlerde yığınları sınırlar; [cap] verilirse üst katmanlara yarım
/// kaydırmalı bir "tepe" katmanı eklenir (daha derin görünüm).
Layout pictogramLayout(String id, String name, List<String> rows, {int maxHeight = 5, bool cap = false, bool stagger = false, int maxTiles = 144}) {
  final effMax = stagger ? maxHeight.clamp(1, 3) : maxHeight;
  final heights = <(int, int), int>{};
  for (var r = 0; r < rows.length; r++) {
    for (var c = 0; c < rows[r].length; c++) {
      final ch = rows[r][c];
      if (ch == '.' || ch == ' ') continue;
      final h = ch == '#' ? 1 : int.parse(ch);
      heights[(c, r)] = h.clamp(1, effMax);
    }
  }
  final slots = <Slot>[];
  if (stagger) {
    // Vita 2B görünüm: z=0 tam silüet; z=1 yalnızca en az 3 taban taşına basan
    // iç kavşaklarda (+1, +1) yarım taş içeride; z=2 yalnızca z=1 kavşaklarının
    // üzerinde (0, 0). Hiçbir taş tam aynı (x, y) üzerinde üst üste binip alttakini gizlemez.
    final layers = <List<Slot>>[];
    final base = <Slot>[
      for (final e in heights.entries) Slot(e.key.$1 * 2, e.key.$2 * 2, 0),
    ];
    layers.add(base);
    if (effMax >= 2) {
      final z1 = <Slot>[];
      heights.forEach((cell, h) {
        if (h < 2) return;
        final (c, r) = cell;
        var sup = 0;
        for (final dc in [0, 1]) {
          for (final dr in [0, 1]) {
            if ((heights[(c + dc, r + dr)] ?? 0) >= 1) sup++;
          }
        }
        if (sup < 3) return;
        final x = c * 2 + 1, y = r * 2 + 1;
        if (!z1.any((o) => (o.x - x).abs() < 2 && (o.y - y).abs() < 2)) {
          z1.add(Slot(x, y, 1));
        }
      });
      if (z1.isNotEmpty) layers.add(z1);
    }
    if (effMax >= 3 && layers.length >= 2) {
      final z1 = layers[1];
      final z2 = <Slot>[];
      heights.forEach((cell, h) {
        if (h < 3) return;
        final (c, r) = cell;
        final x = c * 2, y = r * 2;
        final sup = z1.where((o) => (o.x - x).abs() == 1 && (o.y - y).abs() == 1).length;
        if (sup < 3) return;
        if (!z2.any((o) => (o.x - x).abs() < 2 && (o.y - y).abs() < 2)) {
          z2.add(Slot(x, y, 2));
        }
      });
      if (z2.isNotEmpty) layers.add(z2);
    }
    for (final l in layers) {
      slots.addAll(l);
    }
  } else {
    for (var z = 0; z < effMax; z++) {
      final layer = <Slot>[];
      heights.forEach((cell, h) {
        if (h <= z) return;
        final (c, r) = cell;
        final x = c * 2, y = r * 2;
        final clash = layer.any((o) => (o.x - x).abs() < 2 && (o.y - y).abs() < 2);
        if (!clash) layer.add(Slot(x, y, z));
      });
      slots.addAll(layer);
    }
    if (cap) {
      // Yarım kaydırmalı tepe: komşu yığınların üstüne köprü taşı.
      heights.forEach((cell, h) {
        final (c, r) = cell;
        final hs = [heights[(c + 1, r)], heights[(c, r + 1)], heights[(c + 1, r + 1)]];
        if (h >= 2 && hs.every((x) => x == h)) {
          final x = c * 2 + (h.isOdd ? 1 : 0);
          final y = r * 2 + (h.isOdd ? 1 : 0);
          slots.add(Slot(x, y, h));
        }
      });
    }
  }
  // Tepe taşları birbiriyle çakışmasın (yarım kaydırmalılar komşu olabilir)
  final filtered = <Slot>[];
  for (final s in slots) {
    final clash = filtered.any((o) => o.z == s.z && (o.x - s.x).abs() < 2 && (o.y - s.y).abs() < 2);
    if (!clash) filtered.add(s);
  }
  // Sınır ve tek sayı düzeltmesi: en yüksekteki taşları at
  filtered.sort((a, b) => a.z.compareTo(b.z));
  while (filtered.length > maxTiles || filtered.length.isOdd) {
    final top = filtered.removeLast();
    // Üstünde taş kalmadığından emin ol (en yüksek z sıralı olduğu için kalmaz)
    assert(!filtered.any((o) => o.z == top.z + 1 && (o.x - top.x).abs() < 2 && (o.y - top.y).abs() < 2));
  }
  return Layout(id: id, name: name, slots: filtered);
}
