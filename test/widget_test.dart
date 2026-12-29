import 'package:cim_enerji/tarama.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('3. sıra, 2 sıralı düzende 2. masanın 1. sırasıdır', () {
    expect(konum(3, 2), '2. Masa, 1. Sıra');
  });
}
