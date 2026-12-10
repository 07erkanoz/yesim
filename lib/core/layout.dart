/// Dizilim: taş yuvalarının konumları.
/// Koordinatlar yarım taş birimindedir: bir taş x..x+2, y..y+2 alanını kaplar.
/// z katmandır (0 = masa).
class Slot {
  final int x, y, z;
  const Slot(this.x, this.y, this.z);

  @override
  String toString() => 'Slot($x,$y,$z)';
}

class Layout {
  final String id;
  final String name;
  final List<Slot> slots;

  Layout({required this.id, required this.name, required List<Slot> slots})
      : slots = List.unmodifiable(slots) {
    if (slots.length.isOdd) {
      throw ArgumentError('Dizilim $id tek sayıda taş içeriyor (${slots.length})');
    }
  }

  int get size => slots.length;

  /// x ve y eksenleri yer değiştirmiş kopya (dikey ekranda geniş dizilimler için).
  Layout transposed() => Layout(
      id: '${id}_t', name: name, slots: [for (final s in slots) Slot(s.y, s.x, s.z)]);

  /// Yarım birim cinsinden kapsayan genişlik/yükseklik.
  (int, int) get extent {
    var minX = 1 << 30, minY = 1 << 30, maxX = -(1 << 30), maxY = -(1 << 30);
    for (final s in slots) {
      minX = s.x < minX ? s.x : minX;
      minY = s.y < minY ? s.y : minY;
      maxX = s.x + 2 > maxX ? s.x + 2 : maxX;
      maxY = s.y + 2 > maxY ? s.y + 2 : maxY;
    }
    return (maxX - minX, maxY - minY);
  }

  /// Ekran oranına (genişlik/yükseklik) göre ekranda taşların daha büyük
  /// görüneceği yönelimi seçer. Taş en-boy oranı 1:1.3.
  Layout orientedFor(double viewAspect) {
    final (w, h) = extent;
    final aspect = (w * 50) / (h * 65);
    final aspectT = (h * 50) / (w * 65);
    double fit(double a) => a > viewAspect ? viewAspect / a : a / viewAspect;
    return fit(aspectT) > fit(aspect) * 1.15 ? transposed() : this;
  }
}

/// Dizilimden türetilen komşuluk bilgisi; bir kez hesaplanır, tahtalar paylaşır.
class Geometry {
  final Layout layout;

  /// i yuvasının üstünü örten yuvalar.
  final List<List<int>> coveredBy;

  /// i yuvasının örttüğü (altındaki) yuvalar.
  final List<List<int>> covers;
  final List<List<int>> left;
  final List<List<int>> right;

  /// Dokunan komşular (yanlar, üst ve alt); buz çözülmesi için.
  late final List<List<int>> neighbors = [
    for (var i = 0; i < size; i++) {...left[i], ...right[i], ...coveredBy[i], ...covers[i]}.toList(),
  ];

  /// Kapsayan dikdörtgen (yarım birim).
  final int minX, minY, maxX, maxY, maxZ;

  Geometry._(this.layout, this.coveredBy, this.covers, this.left, this.right,
      this.minX, this.minY, this.maxX, this.maxY, this.maxZ);

  factory Geometry(Layout layout) {
    final s = layout.slots;
    final n = s.length;
    final coveredBy = List.generate(n, (_) => <int>[]);
    final covers = List.generate(n, (_) => <int>[]);
    final left = List.generate(n, (_) => <int>[]);
    final right = List.generate(n, (_) => <int>[]);
    var minX = 1 << 30, minY = 1 << 30, maxX = -(1 << 30), maxY = -(1 << 30);
    var maxZ = 0;
    for (var i = 0; i < n; i++) {
      final a = s[i];
      if (a.x < minX) minX = a.x;
      if (a.y < minY) minY = a.y;
      if (a.x + 2 > maxX) maxX = a.x + 2;
      if (a.y + 2 > maxY) maxY = a.y + 2;
      if (a.z > maxZ) maxZ = a.z;
      for (var j = 0; j < n; j++) {
        if (i == j) continue;
        final b = s[j];
        final dx = b.x - a.x, dy = b.y - a.y;
        final overlapX = dx.abs() < 2, overlapY = dy.abs() < 2;
        if (b.z == a.z + 1 && overlapX && overlapY) {
          coveredBy[i].add(j);
          covers[j].add(i);
        } else if (b.z == a.z && overlapY) {
          if (dx == -2) left[i].add(j);
          if (dx == 2) right[i].add(j);
          if (overlapX) {
            throw ArgumentError('Dizilim ${layout.id}: $a ve $b çakışıyor');
          }
        }
      }
    }
    return Geometry._(layout, coveredBy, covers, left, right, minX, minY, maxX,
        maxY, maxZ);
  }

  int get size => layout.slots.length;
}
