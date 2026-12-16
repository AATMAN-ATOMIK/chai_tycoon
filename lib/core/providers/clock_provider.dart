import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/clock.dart';

/// Injectable time provider; override with [FakeClock] in tests.
final clockProvider = Provider<Clock>((ref) => const SystemClock());
