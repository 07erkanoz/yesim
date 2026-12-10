import 'package:yesim/core/levels.dart';
void main() {
  for (var n = 4; n <= 80; n++) {
    final s = levelSpec(n);
    if (!s.layout.name.startsWith('Bölüm') || s.type != LevelType.normal) print('$n ${s.layout.name} ${s.type.name} ${s.layout.size}');
  }
}
