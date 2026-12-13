/// Taş yüzleri: 0..41
///  0-8   daire 1-9
///  9-17  bambu 1-9
///  18-26 karakter 1-9
///  27-30 rüzgâr (D, G, B, K)
///  31-33 ejder (kırmızı, yeşil, beyaz)
///  34-37 çiçek
///  38-41 mevsim
/// Her yüz yalnızca kendi aynısıyla eşleşir.
enum Suit { dots, bamboo, characters, wind, dragon, flower, season }

abstract final class TileFace {
  static const int count = 42;

  static Suit suitOf(int f) {
    if (f < 9) return Suit.dots;
    if (f < 18) return Suit.bamboo;
    if (f < 27) return Suit.characters;
    if (f < 31) return Suit.wind;
    if (f < 34) return Suit.dragon;
    if (f < 38) return Suit.flower;
    return Suit.season;
  }

  /// Takım içindeki sıra (1 tabanlı).
  static int rankOf(int f) {
    switch (suitOf(f)) {
      case Suit.dots:
        return f + 1;
      case Suit.bamboo:
        return f - 8;
      case Suit.characters:
        return f - 17;
      case Suit.wind:
        return f - 26;
      case Suit.dragon:
        return f - 30;
      case Suit.flower:
        return f - 33;
      case Suit.season:
        return f - 37;
    }
  }

  /// Klasik Mahjong kuralı açıkken 4 çiçek (34..37) kendi arasında,
  /// 4 mevsim (38..41) kendi arasında eşleşir.
  static bool groupFlowersAndSeasons = false;

  static int matchGroup(int f) {
    if (groupFlowersAndSeasons) {
      if (f >= 34 && f < 38) return 34;
      if (f >= 38 && f < 42) return 38;
    }
    return f;
  }

  static bool matches(int a, int b) => matchGroup(a) == matchGroup(b);

  /// Tüm yüzler için dörtlü gruplar (her gruptan 2 çift). Klasik kural
  /// açıkken 34 standart yüzden dörder taş + 4 farklı çiçek + 4 farklı mevsim
  /// (toplam 36 dörtlü = 144 taş) üretilir.
  static List<List<(int, int)>> fullSetQuads() {
    if (groupFlowersAndSeasons) {
      return [
        for (var f = 0; f < 34; f++) [(f, f), (f, f)],
        [(34, 35), (36, 37)],
        [(38, 39), (40, 41)],
      ];
    }
    return [
      for (var f = 0; f < count; f++) [(f, f), (f, f)],
    ];
  }
}
