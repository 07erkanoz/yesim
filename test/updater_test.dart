import 'package:flutter_test/flutter_test.dart';
import 'package:yesim/update/updater.dart';

void main() {
  test('sürüm karşılaştırma sayısal', () {
    expect(Updater.isNewer('1.0.1', '1.0.0'), isTrue);
    expect(Updater.isNewer('1.0.10', '1.0.9'), isTrue);
    expect(Updater.isNewer('1.1.0', '1.0.99'), isTrue);
    expect(Updater.isNewer('1.0.0', '1.0.0'), isFalse);
    expect(Updater.isNewer('0.9.9', '1.0.0'), isFalse);
    expect(Updater.isNewer('2.0', '1.9.9'), isTrue);
  });
}
