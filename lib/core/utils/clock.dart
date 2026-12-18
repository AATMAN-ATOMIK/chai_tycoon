/// Injectable time source so tick deltas, boosts, and offline math stay deterministic.
abstract interface class Clock {
  /// Wall-clock UTC timestamp (used for offline earnings, boosts, and cooldowns).
  DateTime now();

  /// Monotonic elapsed duration backed by a [Stopwatch] in production (used for tick dt).
  Duration get elapsed;
}

/// Production clock returning UTC wall-clock time and monotonic [Stopwatch] elapsed time.
final class SystemClock implements Clock {
  const SystemClock();

  static final Stopwatch _monotonic = Stopwatch()..start();

  @override
  DateTime now() => DateTime.now().toUtc();

  @override
  Duration get elapsed => _monotonic.elapsed;
}

/// Mutable deterministic clock for unit and controller tests.
final class FakeClock implements Clock {
  FakeClock([DateTime? initialTime])
    : _now = (initialTime ?? DateTime.utc(2026, 1, 1, 12, 0)).toUtc();

  DateTime _now;
  Duration _elapsed = Duration.zero;

  @override
  DateTime now() => _now;

  @override
  Duration get elapsed => _elapsed;

  /// Sets wall-clock [now] without moving the monotonic [elapsed] backwards.
  void setNow(DateTime time) {
    _now = time.toUtc();
  }

  /// Advances both wall clock (even if negative) and monotonic [elapsed] (when positive).
  void advance(Duration duration) {
    _now = _now.add(duration);
    if (!duration.isNegative) {
      _elapsed += duration;
    }
  }

  /// Advances only the monotonic [elapsed] clock (e.g. to simulate wall-clock jumps independently).
  void advanceMonotonic(Duration duration) {
    if (!duration.isNegative) {
      _elapsed += duration;
    }
  }
}
