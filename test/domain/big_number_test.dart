import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';

void main() {
  group('BigNumber Initialization & Normalization', () {
    test('normalizes numbers where mantissa >= 10', () {
      final bn = BigNumber(25.0, 2);
      expect(bn.mantissa, closeTo(2.5, 1e-9));
      expect(bn.exponent, equals(3));
    });

    test('normalizes numbers where 0 < mantissa < 1', () {
      final bn = BigNumber(0.045, 5);
      expect(bn.mantissa, closeTo(4.5, 1e-9));
      expect(bn.exponent, equals(3));
    });

    test('handles zero correctly', () {
      final bn = BigNumber(0.0, 100);
      expect(bn.isZero, isTrue);
      expect(bn.mantissa, equals(0.0));
      expect(bn.exponent, equals(0));
      expect(bn, equals(BigNumber.zero));
    });

    test('creates from double correctly', () {
      expect(BigNumber.fromDouble(0), equals(BigNumber.zero));
      expect(BigNumber.fromDouble(1), equals(BigNumber.one));
      expect(BigNumber.fromDouble(1250000), equals(BigNumber(1.25, 6)));
      expect(BigNumber.fromDouble(45.5), equals(BigNumber(4.55, 1)));
    });

    test('parses from standard and scientific strings', () {
      expect(BigNumber.fromString('0'), equals(BigNumber.zero));
      expect(BigNumber.fromString('1.25e6'), equals(BigNumber(1.25, 6)));
      expect(BigNumber.fromString('500'), equals(BigNumber(5.0, 2)));
      expect(BigNumber.fromString('1e12'), equals(BigNumber(1.0, 12)));
    });
  });

  group('BigNumber Arithmetic Operations', () {
    test('addition with same exponent', () {
      final a = BigNumber(1.5, 3); // 1500
      final b = BigNumber(2.5, 3); // 2500
      final result = a + b;
      expect(result, equals(BigNumber(4.0, 3))); // 4000
    });

    test('addition with different exponents', () {
      final a = BigNumber(1.0, 6); // 1,000,000
      final b = BigNumber(5.0, 3); // 5,000
      final result = a + b;
      expect(result.mantissa, closeTo(1.005, 1e-9));
      expect(result.exponent, equals(6));
    });

    test('addition with very large exponent delta retains dominant term', () {
      final large = BigNumber(1.0, 50);
      final tiny = BigNumber(1.0, 5);
      expect(large + tiny, equals(large));
    });

    test('addition with zero', () {
      final a = BigNumber(3.5, 4);
      expect(a + BigNumber.zero, equals(a));
      expect(BigNumber.zero + a, equals(a));
    });

    test('subtraction standard case', () {
      final a = BigNumber(5.0, 6);
      final b = BigNumber(2.0, 6);
      expect(a - b, equals(BigNumber(3.0, 6)));
    });

    test('subtraction with different exponents', () {
      final a = BigNumber(1.0, 4); // 10000
      final b = BigNumber(5.0, 2); // 500
      final result = a - b; // 9500 -> 9.5e3
      expect(result.mantissa, closeTo(9.5, 1e-9));
      expect(result.exponent, equals(3));
    });

    test('subtraction to zero', () {
      final a = BigNumber(4.2, 5);
      expect(a - a, equals(BigNumber.zero));
    });

    test('subtraction below zero clamps to zero or throws', () {
      final small = BigNumber(1.0, 2);
      final large = BigNumber(1.0, 3);
      // Soft currencies in idle games should safely clamp or handle underflow
      expect(small - large, equals(BigNumber.zero));
    });

    test('multiplication', () {
      final a = BigNumber(2.0, 3); // 2000
      final b = BigNumber(3.0, 4); // 30000
      expect(a * b, equals(BigNumber(6.0, 7))); // 60,000,000
    });

    test('multiplication with re-normalization', () {
      final a = BigNumber(5.0, 2);
      final b = BigNumber(4.0, 2);
      // 5 * 4 = 20 -> 2.0e5
      expect(a * b, equals(BigNumber(2.0, 5)));
    });

    test('multiplication with zero', () {
      final a = BigNumber(5.0, 20);
      expect(a * BigNumber.zero, equals(BigNumber.zero));
    });

    test('division', () {
      final a = BigNumber(6.0, 7);
      final b = BigNumber(2.0, 3);
      expect(a / b, equals(BigNumber(3.0, 4)));
    });

    test('division by zero throws ArgumentError', () {
      final a = BigNumber(5.0, 2);
      expect(() => a / BigNumber.zero, throwsArgumentError);
    });

    test('power function (pow)', () {
      final base = BigNumber(2.0, 0);
      final result = base.pow(10); // 1024
      expect(result.mantissa, closeTo(1.024, 1e-9));
      expect(result.exponent, equals(3));
    });
  });

  group('BigNumber Comparisons', () {
    test('greater than and less than', () {
      final a = BigNumber(1.0, 5);
      final b = BigNumber(9.9, 4);
      final c = BigNumber(1.5, 5);

      expect(a > b, isTrue);
      expect(b < a, isTrue);
      expect(c > a, isTrue);
      expect(a < c, isTrue);
      expect(a == BigNumber(1.0, 5), isTrue);
    });

    test('compareTo ordering', () {
      final list = [
        BigNumber(5.0, 10),
        BigNumber(1.0, 2),
        BigNumber(3.0, 50),
        BigNumber.zero,
      ];
      list.sort();
      expect(list, equals([
        BigNumber.zero,
        BigNumber(1.0, 2),
        BigNumber(5.0, 10),
        BigNumber(3.0, 50),
      ]));
    });
  });

  group('Extreme Numbers Beyond Double Limits (1e308+)', () {
    test('handles exponents well beyond standard double max', () {
      final gargantuan1 = BigNumber(2.5, 450);
      final gargantuan2 = BigNumber(4.0, 200);
      final product = gargantuan1 * gargantuan2;

      // 2.5 * 4.0 = 10.0 -> 1.0e(450 + 200 + 1) = 1.0e651
      expect(product.mantissa, closeTo(1.0, 1e-9));
      expect(product.exponent, equals(651));
      expect(product.toJson(), equals('1.0e651'));
    });
  });
}
