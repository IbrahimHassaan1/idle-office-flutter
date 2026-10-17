import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/core/formatters/number_formatter.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';

void main() {
  group('NumberFormatter - Standard Notation', () {
    test('formats numbers below 1000', () {
      expect(NumberFormatter.format(BigNumber.zero), equals('0.00'));
      expect(NumberFormatter.format(BigNumber.fromDouble(5.5)), equals('5.50'));
      expect(NumberFormatter.format(BigNumber.fromDouble(999)), equals('999.00'));
    });

    test('formats thousands (K), millions (M), billions (B), trillions (T)', () {
      expect(NumberFormatter.format(BigNumber(1.25, 3)), equals('1.25K'));
      expect(NumberFormatter.format(BigNumber(4.5, 6)), equals('4.50M'));
      expect(NumberFormatter.format(BigNumber(1.28, 10)), equals('12.80B'));
      expect(NumberFormatter.format(BigNumber(3.1, 12)), equals('3.10T'));
    });

    test('formats large naming thresholds (Qa, Qi, Sx, Sp, Oc, No, Dc)', () {
      expect(NumberFormatter.format(BigNumber(1.0, 15)), equals('1.00Qa'));
      expect(NumberFormatter.format(BigNumber(2.5, 18)), equals('2.50Qi'));
      expect(NumberFormatter.format(BigNumber(7.0, 21)), equals('7.00Sx'));
      expect(NumberFormatter.format(BigNumber(9.9, 24)), equals('9.90Sp'));
    });

    test('formats with currency prefix', () {
      expect(NumberFormatter.format(BigNumber(4.5, 6), prefix: '\$'), equals('\$4.50M'));
    });
  });

  group('NumberFormatter - Scientific Notation', () {
    test('formats scientific numbers', () {
      expect(
        NumberFormatter.format(BigNumber(1.25, 6), style: NotationStyle.scientific),
        equals('1.25e6'),
      );
      expect(
        NumberFormatter.format(BigNumber(4.5, 450), style: NotationStyle.scientific),
        equals('4.50e450'),
      );
    });
  });
}
