/// Injectable time source so tick deltas, boosts, and offline math stay deterministic.
abstract interface class Clock {
  DateTime now();
}

/// Production clock returning UTC wall-clock time.
final class SystemClock implements Clock {
  const SystemClock();

  @override
  DateTime now() => DateTime.now().toUtc();
}

/// Mutable deterministic clock for unit and controller tests.
final class FakeClock implements Clock {
  FakeClock([DateTime? initialTime])
      : _now = (initialTime ?? DateTime.utc(2026, 1, 1, 12, 0)).toUtc();

  DateTime _now;

  @override
  DateTime now() => _now;

  void setNow(DateTime time) {
    _now = time.toUtc();
  }

  void advance(Duration duration) {
    _now = _now.add(duration);
  }
}
