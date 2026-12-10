import 'package:yesim/core/levels.dart';
void main() {
  final types = <LevelType, int>{};
  final names = <String, int>{};
  for (var n = 1; n <= 200; n++) {
    final s = levelSpec(n);
    types[s.type] = (types[s.type] ?? 0) + 1;
    names[s.layout.name.startsWith('Bölüm') ? 'yordamsal' : s.layout.name] = (names[s.layout.name.startsWith('Bölüm') ? 'yordamsal' : s.layout.name] ?? 0) + 1;
  }
  print(types);
  print(names);
  print([for (var n = 20; n <= 200; n += 20) '${n}:${levelSpec(n).layout.size}'].join(' '));
}
