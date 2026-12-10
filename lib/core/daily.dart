import 'layout.dart';
import 'layout_gen.dart';
import 'rng.dart';

/// Günlük bulmaca: tarihten deterministik üretilir, herkes aynı tahtayı oynar.
class DailySpec {
  final DateTime date;
  final Layout layout;
  final int seed;
  final int distinctGroups;
  const DailySpec(this.date, this.layout, this.seed, this.distinctGroups);
}

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

const _monthNames = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];

String monthName(int m) => _monthNames[m - 1];

DailySpec dailySpec(DateTime d) {
  final seed = d.year * 10000 + d.month * 100 + d.day;
  final r = Rng(seed * 2654435761);
  final shapeList = shapes.keys.toList();
  final shape = shapeList[r.nextInt(shapeList.length)];
  final layout = generateLayout(
    'gunluk_$seed',
    '${d.day} ${monthName(d.month)}',
    GenParams(
      cols: 6 + r.nextInt(2),
      rows: 8 + r.nextInt(2),
      layers: 3 + r.nextInt(2),
      shape: shape,
      shrink: 0.18 + r.nextDouble() * 0.08,
      offsetChance: 0.45,
      seed: seed,
    ),
  );
  final lay = layout.size >= 40
      ? layout
      : generateLayout('gunluk_$seed', layout.name,
          GenParams(cols: 6, rows: 8, layers: 3, shape: 'kare', seed: seed));
  return DailySpec(d, lay, seed * 31 + 11, 26);
}
