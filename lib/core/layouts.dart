import 'layout.dart';

/// Yardımcı: bir satırda [from, to] (taş sütunu, dahil) arası taşlar.
List<Slot> _row(int y, int fromCol, int toCol, int z, {int xOffset = 0}) => [
      for (var c = fromCol; c <= toCol; c++) Slot(c * 2 + xOffset, y, z),
    ];

List<Slot> _rect(int col0, int row0, int cols, int rows, int z,
        {int xOffset = 0, int yOffset = 0}) =>
    [
      for (var r = 0; r < rows; r++)
        for (var c = 0; c < cols; c++)
          Slot((col0 + c) * 2 + xOffset, (row0 + r) * 2 + yOffset, z),
    ];

/// Klasik kaplumbağa dizilimi (geleneksel, 144 taş).
final Layout turtle = Layout(id: 'kaplumbaga', name: 'Kaplumbağa', slots: [
  ..._row(0, 1, 12, 0),
  ..._row(2, 3, 10, 0),
  ..._row(4, 2, 11, 0),
  ..._row(6, 1, 12, 0),
  ..._row(8, 1, 12, 0),
  ..._row(10, 2, 11, 0),
  ..._row(12, 3, 10, 0),
  ..._row(14, 1, 12, 0),
  const Slot(0, 7, 0),
  const Slot(26, 7, 0),
  const Slot(28, 7, 0),
  ..._rect(4, 1, 6, 6, 1),
  ..._rect(5, 2, 4, 4, 2),
  ..._rect(6, 3, 2, 2, 3),
  const Slot(13, 7, 4),
]);

/// Piramit: 4 katmanlı kare piramit, 120 taş.
final Layout pyramid = Layout(id: 'piramit', name: 'Piramit', slots: [
  ..._rect(0, 0, 8, 8, 0), // 64
  ..._rect(0, 0, 6, 6, 1, xOffset: 2, yOffset: 2), // 36
  ..._rect(0, 0, 4, 4, 2, xOffset: 4, yOffset: 4), // 16
  ..._rect(0, 0, 2, 2, 3, xOffset: 6, yOffset: 6), // 4
]);

/// Dikey ekrana uygun kompakt kule, 72 taş.
final Layout tower = Layout(id: 'kule', name: 'Kule', slots: [
  ..._rect(0, 0, 4, 8, 0), // 32
  ..._rect(0, 0, 4, 6, 1, yOffset: 2), // 24
  ..._rect(0, 0, 2, 6, 2, xOffset: 2, yOffset: 2), // 12
  ..._rect(0, 0, 2, 2, 3, xOffset: 2, yOffset: 6), // 4
]);

/// Köprü: yarım kaydırmalı katmanlar, 108 taş.
final Layout bridge = Layout(id: 'kopru', name: 'Köprü', slots: [
  ..._rect(0, 0, 10, 2, 0), // 20 üst kiriş
  ..._rect(0, 4, 10, 2, 0), // 20 alt kiriş
  ..._rect(0, 2, 2, 2, 0), // 4 sol ayak
  ..._rect(8, 2, 2, 2, 0), // 4 sağ ayak
  ..._rect(0, 0, 9, 2, 1, xOffset: 1, yOffset: 1), // 18
  ..._rect(0, 4, 9, 2, 1, xOffset: 1, yOffset: -1), // 18
  ..._rect(0, 0, 8, 2, 2, xOffset: 2, yOffset: 2), // 16
  ..._rect(0, 0, 4, 2, 3, xOffset: 6, yOffset: 2), // 8
]);

final List<Layout> allLayouts = [turtle, pyramid, bridge, tower];
