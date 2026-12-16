import 'package:chai_tycoon/core/utils/number_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('NumberFormatter.format', () {
    test('formats values below 1,000 as whole numbers by default', () {
      expect(NumberFormatter.format(0), '0');
      expect(NumberFormatter.format(42.9), '42');
      expect(NumberFormatter.format(999), '999');
    });

    test('formats K, M, B, T suffixes cleanly', () {
      expect(NumberFormatter.format(1000), '1K');
      expect(NumberFormatter.format(1200), '1.2K');
      expect(NumberFormatter.format(3400000), '3.4M');
      expect(NumberFormatter.format(5600000000), '5.6B');
      expect(NumberFormatter.format(7800000000000), '7.8T');
    });

    test('promotes boundary values instead of showing 1000K', () {
      expect(NumberFormatter.format(999999), '1M');
    });

    test('handles negatives, NaN, and infinity safely', () {
      expect(NumberFormatter.format(-1500), '-1.5K');
      expect(NumberFormatter.format(double.nan), '0');
      expect(NumberFormatter.format(double.infinity), '0');
    });
  });

  group('NumberFormatter.formatRate', () {
    test('preserves tenths for small fractional rates', () {
      expect(NumberFormatter.formatRate(0), '0/s');
      expect(NumberFormatter.formatRate(1.5), '1.5/s');
      expect(NumberFormatter.formatRate(1250), '1.3K/s');
    });
  });
}
