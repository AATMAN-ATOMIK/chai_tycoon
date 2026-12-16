import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';

/// Separate lightweight combo state (0..10) kept outside [GameState]
/// so rapid taps and combo decay never emit full game state snapshots.
final comboProvider = NotifierProvider<ComboNotifier, int>(ComboNotifier.new);

final class ComboNotifier extends Notifier<int> {
  Timer? _decayTimer;

  @override
  int build() {
    ref.onDispose(_cancelTimer);
    return 0;
  }

  /// Increments combo up to [AppConstants.maxCombo] and resets the decay timer.
  int registerTap() {
    final next = state < AppConstants.maxCombo ? state + 1 : state;
    state = next;
    _scheduleDecay();
    return next;
  }

  void reset() {
    _cancelTimer();
    if (state != 0) state = 0;
  }

  void _scheduleDecay() {
    _cancelTimer();
    _decayTimer = Timer(AppConstants.comboDecayDuration, _onDecayTick);
  }

  void _onDecayTick() {
    if (state <= 0) {
      _cancelTimer();
      return;
    }
    state = state - 1;
    if (state > 0) {
      _scheduleDecay();
    } else {
      _cancelTimer();
    }
  }

  void _cancelTimer() {
    _decayTimer?.cancel();
    _decayTimer = null;
  }
}
