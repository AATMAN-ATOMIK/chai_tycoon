import 'package:chai_tycoon/core/utils/duration_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DurationFormatter.formatCountdown', () {
    test('formats minutes and seconds as MM:SS', () {
      expect(
        DurationFormatter.formatCountdown(
          const Duration(minutes: 9, seconds: 42),
        ),
        '09:42',
      );
      expect(
        DurationFormatter.formatCountdown(const Duration(seconds: 5)),
        '00:05',
      );
    });

    test('includes hours when duration is 1 hour or longer', () {
      expect(
        DurationFormatter.formatCountdown(
          const Duration(hours: 1, minutes: 5, seconds: 3),
        ),
        '01:05:03',
      );
    });

    test('clamps negative durations to 00:00', () {
      expect(
        DurationFormatter.formatCountdown(const Duration(seconds: -10)),
        '00:00',
      );
    });
  });

  group('DurationFormatter.formatElapsed', () {
    test('formats seconds, minutes, and hours cleanly', () {
      expect(
        DurationFormatter.formatElapsed(const Duration(seconds: 45)),
        '45s',
      );
      expect(
        DurationFormatter.formatElapsed(
          const Duration(minutes: 2, seconds: 15),
        ),
        '2m 15s',
      );
      expect(
        DurationFormatter.formatElapsed(const Duration(hours: 2, minutes: 15)),
        '2h 15m',
      );
      expect(DurationFormatter.formatElapsed(const Duration(hours: 8)), '8h');
    });

    test('clamps negative elapsed durations to 0s', () {
      expect(
        DurationFormatter.formatElapsed(const Duration(minutes: -3)),
        '0s',
      );
    });
  });
}
