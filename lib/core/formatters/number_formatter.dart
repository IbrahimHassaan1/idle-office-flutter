import 'dart:math' as math;
import 'package:idle_office_tycoon/domain/models/big_number.dart';

enum NotationStyle {
  standard,
  scientific,
  engineering,
}

class NumberFormatter {
  static const List<String> standardSuffixes = [
    '',   // < 1K
    'K',  // Thousand (1e3)
    'M',  // Million (1e6)
    'B',  // Billion (1e9)
    'T',  // Trillion (1e12)
    'Qa', // Quadrillion (1e15)
    'Qi', // Quintillion (1e18)
    'Sx', // Sextillion (1e21)
    'Sp', // Septillion (1e24)
    'Oc', // Octillion (1e27)
    'No', // Nonillion (1e30)
    'Dc', // Decillion (1e33)
    'Ud', // Undecillion (1e36)
    'Dd', // Duodecillion (1e39)
    'Td', // Tredecillion (1e42)
    'Qad',// Quattuordecillion (1e45)
    'Qid',// Quindecillion (1e48)
    'Sxd',// Sexdecillion (1e51)
    'Spd',// Septendecillion (1e54)
    'Ocd',// Octodecillion (1e57)
    'Nod',// Novemdecillion (1e60)
    'Vg', // Vigintillion (1e63)
  ];

  /// Formats a [BigNumber] into a human-readable string according to the
  /// selected [NotationStyle] and optional [prefix] (e.g. '$').
  static String format(
    BigNumber number, {
    NotationStyle style = NotationStyle.standard,
    int decimals = 2,
    String prefix = '',
  }) {
    if (number.isZero) {
      return '$prefix${(0.0).toStringAsFixed(decimals)}';
    }

    if (style == NotationStyle.scientific || number.exponent >= 66) {
      final manStr = number.mantissa.toStringAsFixed(decimals);
      return '$prefix${manStr}e${number.exponent}';
    }

    if (number.exponent < 3) {
      final double val = number.mantissa * math.pow(10.0, number.exponent);
      return '$prefix${val.toStringAsFixed(decimals)}';
    }

    final int tier = number.exponent ~/ 3;
    final int remainder = number.exponent % 3;

    final double scaledMantissa = number.mantissa * math.pow(10.0, remainder);
    final String suffix = tier < standardSuffixes.length
        ? standardSuffixes[tier]
        : 'e${number.exponent}';

    return '$prefix${scaledMantissa.toStringAsFixed(decimals)}$suffix';
  }
}
