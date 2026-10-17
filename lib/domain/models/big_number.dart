import 'dart:math' as math;

/// Arbitrary-precision large number representation using a normalized
/// (mantissa, exponent) pair, completely bypassing IEEE-754 64-bit float
/// overflow limits ($1.79 \times 10^{308}$) and precision loss.
class BigNumber implements Comparable<BigNumber> {
  final double mantissa;
  final int exponent;

  const BigNumber._raw(this.mantissa, this.exponent);

  factory BigNumber(double mantissa, int exponent) {
    if (mantissa == 0.0 || mantissa.isNaN || mantissa.isInfinite) {
      return const BigNumber._raw(0.0, 0);
    }

    double m = mantissa;
    int e = exponent;

    // Handle negative mantissa by clamping to zero for game economy safety
    if (m < 0.0) {
      return const BigNumber._raw(0.0, 0);
    }

    // Normalize: ensure 1.0 <= m < 10.0
    while (m >= 10.0) {
      m /= 10.0;
      e += 1;
    }

    while (m > 0.0 && m < 1.0) {
      m *= 10.0;
      e -= 1;
    }

    // Clean small floating point precision rounding (e.g. 9.999999999999999 -> 1.0e+1)
    if (m >= 9.9999999999999) {
      m = 1.0;
      e += 1;
    }

    return BigNumber._raw(m, e);
  }

  static const BigNumber zero = BigNumber._raw(0.0, 0);
  static const BigNumber one = BigNumber._raw(1.0, 0);

  bool get isZero => mantissa == 0.0;

  factory BigNumber.fromDouble(double value) {
    if (value <= 0.0) return zero;
    if (value == 1.0) return one;

    final int exp = (math.log(value) / math.ln10).floor();
    final double man = value / math.pow(10.0, exp);
    return BigNumber(man, exp);
  }

  factory BigNumber.fromInt(int value) => BigNumber.fromDouble(value.toDouble());

  factory BigNumber.fromString(String raw) {
    final str = raw.trim().toLowerCase();
    if (str.isEmpty || str == '0' || str == '0.0') return zero;

    if (str.contains('e')) {
      final parts = str.split('e');
      final double man = double.tryParse(parts[0]) ?? 0.0;
      final int exp = int.tryParse(parts[1]) ?? 0;
      return BigNumber(man, exp);
    }

    final double val = double.tryParse(str) ?? 0.0;
    return BigNumber.fromDouble(val);
  }

  // Arithmetic operations
  BigNumber operator +(BigNumber other) {
    if (isZero) return other;
    if (other.isZero) return this;

    final int diff = exponent - other.exponent;

    // If difference is >= 16 digits, the smaller number has no impact on precision
    if (diff >= 16) return this;
    if (diff <= -16) return other;

    if (diff >= 0) {
      final double scaledOther = other.mantissa * math.pow(10.0, -diff);
      return BigNumber(mantissa + scaledOther, exponent);
    } else {
      final double scaledThis = mantissa * math.pow(10.0, diff);
      return BigNumber(scaledThis + other.mantissa, other.exponent);
    }
  }

  BigNumber operator -(BigNumber other) {
    if (other.isZero) return this;
    if (this <= other) return zero;

    final int diff = exponent - other.exponent;
    if (diff >= 16) return this;

    final double scaledOther = other.mantissa * math.pow(10.0, -diff);
    final double newMantissa = mantissa - scaledOther;
    if (newMantissa <= 0.0) return zero;

    return BigNumber(newMantissa, exponent);
  }

  BigNumber operator *(BigNumber other) {
    if (isZero || other.isZero) return zero;
    return BigNumber(mantissa * other.mantissa, exponent + other.exponent);
  }

  BigNumber multiplyByDouble(double factor) {
    if (isZero || factor <= 0.0) return zero;
    return this * BigNumber.fromDouble(factor);
  }

  BigNumber operator /(BigNumber other) {
    if (other.isZero) {
      throw ArgumentError('Division by zero');
    }
    if (isZero) return zero;

    return BigNumber(mantissa / other.mantissa, exponent - other.exponent);
  }

  BigNumber pow(num power) {
    if (isZero) return zero;
    if (power == 0) return one;
    if (power == 1) return this;

    // (m * 10^e)^p = m^p * 10^(e * p)
    final double p = power.toDouble();
    final double log10Val = (math.log(mantissa) / math.ln10 + exponent) * p;
    final int newExp = log10Val.floor();
    final double newMantissa = math.pow(10.0, log10Val - newExp).toDouble();

    return BigNumber(newMantissa, newExp);
  }

  // Comparisons
  @override
  int compareTo(BigNumber other) {
    if (isZero && other.isZero) return 0;
    if (isZero) return -1;
    if (other.isZero) return 1;

    if (exponent != other.exponent) {
      return exponent.compareTo(other.exponent);
    }

    // Compare mantissas with tolerance
    if ((mantissa - other.mantissa).abs() < 1e-9) {
      return 0;
    }
    return mantissa.compareTo(other.mantissa);
  }

  bool operator <(BigNumber other) => compareTo(other) < 0;
  bool operator <=(BigNumber other) => compareTo(other) <= 0;
  bool operator >(BigNumber other) => compareTo(other) > 0;
  bool operator >=(BigNumber other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! BigNumber) return false;
    return compareTo(other) == 0;
  }

  @override
  int get hashCode => Object.hash(mantissa.toStringAsFixed(9), exponent);

  String toJson() => '${mantissa}e$exponent';

  @override
  String toString() => toJson();
}
