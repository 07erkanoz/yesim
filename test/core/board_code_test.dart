import 'package:flutter_test/flutter_test.dart';
import 'package:yesim/core/board_code.dart';

void main() {
  test('tahta kodu gidiş-dönüş', () {
    for (final c in [
      const BoardCode(0, 0, 0),
      const BoardCode(255, 2, BoardCode.maxSeed),
      const BoardCode(17, 1, 123456),
      const BoardCode(71, 2, 9999999),
    ]) {
      final code = c.encode();
      expect(code, matches(RegExp(r'^[0-9A-Z]{4}-[0-9A-Z]{4}$')));
      expect(BoardCode.decode(code), c);
      // Küçük harf, boşluk ve tiresiz yazım da kabul edilir.
      expect(BoardCode.decode(code.toLowerCase().replaceAll('-', ' ')), c);
    }
  });

  test('karışan harfler düzeltilir, bozuk kod reddedilir', () {
    final code = const BoardCode(5, 1, 4242).encode();
    expect(BoardCode.decode(code.replaceAll('0', 'O').replaceAll('1', 'I')), const BoardCode(5, 1, 4242));
    expect(BoardCode.decode('ABC'), isNull);
    expect(BoardCode.decode('UUUU-UUUU'), isNull);
    // Tek karakter değişikliklerinin büyük çoğunluğu sağlamaya takılır.
    var caught = 0, total = 0;
    const alpha = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
    final raw = code.replaceAll('-', '');
    for (var i = 0; i < raw.length; i++) {
      for (final ch in alpha.split('')) {
        if (ch == raw[i]) continue;
        total++;
        final bad = raw.substring(0, i) + ch + raw.substring(i + 1);
        if (BoardCode.decode(bad) == null) caught++;
      }
    }
    expect(caught / total, greaterThan(0.9));
  });
}
