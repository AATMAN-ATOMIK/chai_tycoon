import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/providers/service_providers.dart';
import '../core/services/storage/prefs_storage_service.dart';
import '../core/utils/clock.dart';
import '../features/game/data/game_save_repository.dart';
import '../features/game/domain/game_engine.dart';
import '../features/game/domain/game_state.dart';
import '../features/game/domain/offline_calculator.dart';
import '../features/game/presentation/game_controller.dart';
import '../features/game/presentation/game_providers.dart';
import 'app.dart';

/// Initializes storage, restores the saved game, and applies offline earnings.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final storage = PrefsStorageService(prefs);
  final clock = const SystemClock();
  final now = clock.now();

  final saveRepo = GameSaveRepository(storage);
  final loaded = await saveRepo.load(fallbackNow: now);

  GameState initialState = loaded ?? GameState.initial(now: now);
  OfflineEarningsResult? offlineResult;

  if (loaded != null) {
    if (now.isBefore(loaded.lastSavedAt)) {
      // Wall clock moved backwards since last save: ignore negative elapsed time.
      initialState = loaded;
    } else {
      final offlineCps = GameEngine.calculateOfflineCps(loaded);
      offlineResult = OfflineCalculator.calculate(
        lastSavedAt: loaded.lastSavedAt,
        now: now,
        cps: offlineCps,
      );
      initialState = GameEngine.applyOfflineEarnings(
        loaded,
        earnedCoins: offlineResult.earnedCoins,
        now: now,
      );
    }
  }

  final overrides = <Override>[
    storageServiceProvider.overrideWithValue(storage),
    initialGameStateProvider.overrideWithValue(initialState),
    initialOfflineEarningsProvider.overrideWithValue(
      offlineResult != null && offlineResult.shouldShowDialog
          ? offlineResult
          : null,
    ),
  ];

  runApp(ProviderScope(overrides: overrides, child: const ChaiEmpireApp()));
}
