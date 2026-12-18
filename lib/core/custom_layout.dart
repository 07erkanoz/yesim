import 'game.dart';
import 'layout.dart';

/// Dizilim editörünün ızgarası: taşlar tam taş hücrelerine (yarım birimde
/// 2'nin katları) ve katmanlara yerleşir. Üst katmandaki taş, hemen altında aynı
/// hücrede taş varsa konabilir; alttaki kaldırılınca üstündekiler de kalkar.
class EditorGrid {
  final int cols, rows, layers;
  final Set<(int, int, int)> cells = {};

  EditorGrid({this.cols = 10, this.rows = 8, this.layers = 4});

  static const minTiles = 8;
  static const maxTiles = 144;

  int get count => cells.length;
  bool has(int x, int y, int z) => cells.contains((x, y, z));

  /// Hücreye dokunuş: boşsa (ve altı destekliyse) taş koyar, doluysa kaldırır.
  /// Değişiklik olduysa true.
  bool toggle(int x, int y, int z) {
    if (x < 0 || y < 0 || z < 0 || x >= cols || y >= rows || z >= layers) return false;
    if (has(x, y, z)) {
      for (var k = z; k < layers; k++) {
        cells.remove((x, y, k));
      }
      return true;
    }
    if (z > 0 && !has(x, y, z - 1)) return false;
    if (count >= maxTiles) return false;
    cells.add((x, y, z));
    return true;
  }

  void clear() => cells.clear();

  /// Kullanıcıya gösterilecek sorun (yoksa null).
  String? problem() {
    if (count < minTiles) return 'En az $minTiles taş koy';
    if (count.isOdd) return 'Taş sayısı çift olmalı (şu an $count)';
    return null;
  }

  Layout toLayout(String id, String name) {
    final sorted = cells.toList()
      ..sort((a, b) => a.$3 != b.$3 ? a.$3.compareTo(b.$3) : (a.$2 != b.$2 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1)));
    return Layout(id: id, name: name, slots: [for (final c in sorted) Slot(c.$1 * 2, c.$2 * 2, c.$3)]);
  }

  /// Kaydedilmiş dizilimi ızgaraya yükler (ızgaraya sığmayanlar atlanır).
  void load(Layout l) {
    cells.clear();
    if (l.slots.isEmpty) return;
    var minX = 1 << 30, minY = 1 << 30;
    for (final s in l.slots) {
      if (s.x < minX) minX = s.x;
      if (s.y < minY) minY = s.y;
    }
    for (final s in l.slots) {
      final x = (s.x - minX) ~/ 2, y = (s.y - minY) ~/ 2;
      if (x < cols && y < rows && s.z < layers) cells.add((x, y, s.z));
    }
  }

  /// Dizilim çözülebilir biçimde dağıtılabiliyor mu (birkaç tohumla denenir).
  static bool dealable(Layout l) {
    for (final seed in [1, 7, 42]) {
      try {
        Game.newGame(l, seed);
        return true;
      } on StateError {
        continue;
      }
    }
    return false;
  }
}

/// Kayıtlı özel dizilim JSON biçimi: {"name": "...", "s": [x, y, z, x, y, z, ...]}.
Map<String, dynamic> customLayoutToJson(Layout l) => {
      'name': l.name,
      's': [for (final s in l.slots) ...[s.x, s.y, s.z]],
    };

Layout? customLayoutFromJson(Map<String, dynamic> j, int index) {
  try {
    final raw = (j['s'] as List).cast<int>();
    if (raw.length % 3 != 0) return null;
    final slots = [for (var i = 0; i < raw.length; i += 3) Slot(raw[i], raw[i + 1], raw[i + 2])];
    if (slots.length.isOdd || slots.isEmpty) return null;
    return Layout(id: 'ozel_$index', name: j['name'] as String? ?? 'Dizilimim', slots: slots);
  } catch (_) {
    return null;
  }
}
