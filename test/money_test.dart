import 'package:flutter_test/flutter_test.dart';
import 'package:road_ledger/models/money.dart';

void main() {
  test('formats minor units in the chosen currency', () {
    expect(formatMoney(123456), '৳1,234.56');
    expect(formatMoney(500, currency: 'USD'), '\$5.00');
    expect(formatMoney(-250, currency: 'EUR'), '-€2.50');
  });

  test('signed format marks gains with a plus', () {
    expect(formatSigned(1000), '+৳10.00');
    expect(formatSigned(-1000), '-৳10.00');
    expect(formatSigned(0), '৳0.00');
  });

  test('parses typed amounts into minor units', () {
    expect(parseMoney('1,250.5'), 125050);
    expect(parseMoney(' 12 '), 1200);
    expect(parseMoney(''), 0);
    expect(parseMoney('abc'), 0);
    expect(parseMoney('0.1'), 10);
  });

  test('editable text round-trips and leaves zero empty', () {
    expect(editableMoney(125050), '1250.50');
    expect(editableMoney(0), '');
    expect(parseMoney(editableMoney(9999)), 9999);
  });
}
