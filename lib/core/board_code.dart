/// Paylaşılabilir tahta kodu: Serbest Oyun'daki bir tahtayı (dizilim, zorluk,
/// karıştırma tohumu) 8 karakterlik bir koda çevirir, ör. `7KQ2-M9XA`.
///
/// Crockford Base32 kullanılır: karışan harfler (O/0, I/L/1, U) yoktur, küçük
/// harf ve tire önemsizdir. 40 bit = dizilim 8 + zorluk 2 + tohum 25 + sağlama 5.
/// Sağlama sayesinde yanlış yazılan kodların çoğu geçersiz sayılır.
class BoardCode {
  final int choice; // Serbest Oyun dizilim sırası (0..255)
  final int difficulty; // 0 kolay, 1 normal, 2 zor
  final int seed; // 0..maxSeed

  const BoardCode(this.choice, this.difficulty, this.seed);

  static const maxSeed = (1 << 25) - 1;
  static const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

  static int _check(int payload) {
    // Basit karıştırmalı sağlama: 35 bitlik yükü 5'er bitlik parçalara bölüp
    // konuma göre ağırlıklı toplar.
    var sum = 0;
    for (var i = 0; i < 7; i++) {
      sum += ((payload >> (i * 5)) & 31) * (i * 2 + 3);
    }
    return sum % 31;
  }

  /// `XXXX-XXXX` biçiminde kod.
  String encode() {
    assert(choice >= 0 && choice < 256 && difficulty >= 0 && difficulty < 3);
    final payload = (choice << 27) | (difficulty << 25) | (seed & maxSeed);
    final v = (payload << 5) | _check(payload);
    final b = StringBuffer();
    for (var i = 7; i >= 0; i--) {
      b.write(_alphabet[(v >> (i * 5)) & 31]);
      if (i == 4) b.write('-');
    }
    return b.toString();
  }

  /// Kodu çözer; geçersizse null.
  static BoardCode? decode(String text) {
    final s = text
        .toUpperCase()
        .replaceAll(RegExp(r'[\s\-_.]'), '')
        .replaceAll('O', '0')
        .replaceAll(RegExp('[IL]'), '1');
    if (s.length != 8) return null;
    var v = 0;
    for (final ch in s.split('')) {
      final k = _alphabet.indexOf(ch);
      if (k < 0) return null;
      v = (v << 5) | k;
    }
    final payload = v >> 5;
    if (_check(payload) != (v & 31)) return null;
    final diff = (payload >> 25) & 3;
    if (diff > 2) return null;
    return BoardCode(payload >> 27, diff, payload & maxSeed);
  }

  @override
  bool operator ==(Object o) => o is BoardCode && o.choice == choice && o.difficulty == difficulty && o.seed == seed;

  @override
  int get hashCode => Object.hash(choice, difficulty, seed);
}
