import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:chai_tycoon/features/game/domain/offline_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OfflineCalculator', () {
    test('does not show Welcome Back dialog if away <= 60 seconds', () {
      final clock = FakeClock(DateTime.utc(2026, 1, 1, 12, 0, 0));
      final savedAt = clock.now();
      clock.advance(const Duration(seconds: 60));

      final result = OfflineCalculator.calculate(
        lastSavedAt: savedAt,
        now: clock.now(),
        cps: 10,
      );

      expect(result.awayDuration, const Duration(seconds: 60));
      expect(result.earnedCoins, closeTo(600, 1e-6));
      expect(result.shouldShowDialog, isFalse);
    });

    test('shows Welcome Back dialog if away > 60 seconds and earned > 0', () {
      final clock = FakeClock(DateTime.utc(2026, 1, 1, 12, 0, 0));
      final savedAt = clock.now();
      clock.advance(const Duration(seconds: 61));

      final result = OfflineCalculator.calculate(
        lastSavedAt: savedAt,
        now: clock.now(),
        cps: 10,
      );

      expect(result.earnedCoins, closeTo(610, 1e-6));
      expect(result.shouldShowDialog, isTrue);
    });

    test('caps offline earnings at 8 hours by default', () {
      final clock = FakeClock(DateTime.utc(2026, 1, 1, 0, 0, 0));
      final savedAt = clock.now();
      clock.advance(const Duration(hours: 12));

      final result = OfflineCalculator.calculate(
        lastSavedAt: savedAt,
        now: clock.now(),
        cps: 5,
      );

      expect(result.awayDuration, const Duration(hours: 12));
      expect(result.cappedDuration, const Duration(hours: 8));
      expect(result.earnedCoins, closeTo(5.0 * 8 * 3600, 1e-6));
      expect(result.shouldShowDialog, isTrue);
    });

    test('does not show dialog when cps is 0', () {
      final clock = FakeClock(DateTime.utc(2026, 1, 1, 12, 0, 0));
      final savedAt = clock.now();
      clock.advance(const Duration(minutes: 30));

      final result = OfflineCalculator.calculate(
        lastSavedAt: savedAt,
        now: clock.now(),
        cps: 0,
      );

      expect(result.earnedCoins, 0);
      expect(result.shouldShowDialog, isFalse);
    });
  });
}
