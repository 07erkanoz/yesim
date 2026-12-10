/// Platformlar arası deterministik 32-bit RNG (mulberry32).
/// Aynı seed her cihazda aynı tahtayı üretir.
class Rng {
  int _s;

  Rng(int seed) : _s = (seed ^ 0x9E3779B9) & 0xFFFFFFFF;

  static int _imul(int a, int b) => (a * b) & 0xFFFFFFFF;

  int nextU32() {
    _s = (_s + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _s;
    t = _imul(t ^ (t >>> 15), t | 1);
    t = (t ^ (t + _imul(t ^ (t >>> 7), t | 61))) & 0xFFFFFFFF;
    return (t ^ (t >>> 14)) & 0xFFFFFFFF;
  }

  /// [0, max) aralığında tamsayı.
  int nextInt(int max) {
    assert(max > 0);
    return nextU32() % max;
  }

  double nextDouble() => nextU32() / 4294967296.0;

  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
  }
}
