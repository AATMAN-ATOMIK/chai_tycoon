/// Formats coin amounts and rates compactly (e.g. 1.2K, 3.4M, 5.6B, 7.8T).
abstract final class NumberFormatter {
  static const List<({double threshold, String suffix})> _suffixes = [
    (threshold: 1e18, suffix: 'Qi'),
    (threshold: 1e15, suffix: 'Qa'),
    (threshold: 1e12, suffix: 'T'),
    (threshold: 1e9, suffix: 'B'),
    (threshold: 1e6, suffix: 'M'),
    (threshold: 1e3, suffix: 'K'),
  ];

  /// Formats [value] for coin displays.
  ///
  /// Values below 1,000 are shown as whole numbers unless [decimalsBelowThousand] > 0.
  static String format(
    double value, {
    int decimalsBelowThousand = 0,
  }) {
    if (value.isNaN || value.isInfinite) {
      return '0';
    }
    if (value < 0) {
      return '-${format(-value, decimalsBelowThousand: decimalsBelowThousand)}';
    }
    if (value < 1000) {
      if (decimalsBelowThousand <= 0) {
        return value.floor().toString();
      }
      return _trimTrailingZeros(value.toStringAsFixed(decimalsBelowThousand));
    }

    for (var i = 0; i < _suffixes.length; i++) {
      final entry = _suffixes[i];
      if (value >= entry.threshold) {
        final scaled = value / entry.threshold;
        final rounded = double.parse(scaled.toStringAsFixed(1));
        // Promote to the next suffix if 1-decimal rounding hits 1000.0 (e.g. 999999 -> 1M).
        if (rounded >= 1000 && i > 0) {
          final next = _suffixes[i - 1];
          final nextScaled = value / next.threshold;
          return '${_trimTrailingZeros(nextScaled.toStringAsFixed(1))}${next.suffix}';
        }
        return '${_trimTrailingZeros(rounded.toStringAsFixed(1))}${entry.suffix}';
      }
    }

    return value.floor().toString();
  }

  /// Formats a coins-per-second rate, keeping 1 decimal place below 1,000 when fractional.
  static String formatRate(double cps) {
    if (cps.isNaN || cps.isInfinite || cps <= 0) {
      return '0/s';
    }
    final hasFraction = (cps - cps.roundToDouble()).abs() > 0.05;
    final formatted = format(
      cps,
      decimalsBelowThousand: cps < 1000 && hasFraction ? 1 : 0,
    );
    return '$formatted/s';
  }

  static String _trimTrailingZeros(String raw) {
    if (!raw.contains('.')) return raw;
    return raw.replaceFirst(RegExp(r'\.?0+$'), '');
  }
}
