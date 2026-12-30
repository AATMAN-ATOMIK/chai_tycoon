import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/constants/supabase_config.dart';
import '../core/providers/service_providers.dart';
import '../core/services/auth/auth_repository.dart';
import '../core/services/auth/supabase_auth_repository.dart';
import '../core/services/storage/prefs_storage_service.dart';
import '../core/utils/clock.dart';
import '../features/cloud_save/data/cloud_save_repository.dart';
import '../features/cloud_save/data/supabase_cloud_save_repository.dart';
import '../features/cloud_save/presentation/cloud_save_providers.dart';
import '../features/leaderboard/data/leaderboard_repository.dart';
import '../features/leaderboard/data/supabase_leaderboard_repository.dart';
import '../features/leaderboard/presentation/leaderboard_providers.dart';
import '../features/game/data/game_save_repository.dart';
import '../features/game/domain/game_engine.dart';
import '../features/game/domain/game_state.dart';
import '../features/game/domain/offline_calculator.dart';
import '../features/game/presentation/game_controller.dart';
import '../features/game/presentation/game_providers.dart';
import '../features/settings/data/settings_repository.dart';
import '../features/settings/presentation/settings_controller.dart';
import 'app.dart';

/// Initializes storage, optionally connects Supabase (never blocking offline
/// startup), restores the saved game, and applies offline earnings.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final storage = PrefsStorageService(prefs);
  final clock = const SystemClock();
  final now = clock.now();

  var supabaseReady = false;
  AuthRepository? authRepo;
  CloudSaveRepository? cloudSaveRepo;
  LeaderboardRepository? leaderboardRepo;

  if (SupabaseConfig.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        publishableKey: SupabaseConfig.anonKey,
      ).timeout(SupabaseConfig.requestTimeout);
      final client = Supabase.instance.client;
      authRepo = SupabaseAuthRepository(client);
      cloudSaveRepo = SupabaseCloudSaveRepository(client);
      leaderboardRepo = SupabaseLeaderboardRepository(
        client: client,
        storage: storage,
        clock: clock,
      );
      supabaseReady = true;
      // No anonymous sign-in: players start signed out and play locally until
      // they explicitly sign in with Google or Discord.
    } catch (error, stackTrace) {
      developer.log(
        'Supabase initialization failed; continuing in offline mode.',
        name: 'bootstrap',
        error: error,
        stackTrace: stackTrace,
      );
      authRepo?.dispose();
      authRepo = null;
      cloudSaveRepo = null;
      leaderboardRepo = null;
      supabaseReady = false;
    }
  }

  final saveRepo = GameSaveRepository(storage);
  final loaded = await saveRepo.load(fallbackNow: now);
  final initialSettings = await SettingsRepository(storage).load();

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
    initialSettingsProvider.overrideWithValue(initialSettings),
    initialGameStateProvider.overrideWithValue(initialState),
    initialOfflineEarningsProvider.overrideWithValue(
      offlineResult != null && offlineResult.shouldShowDialog
          ? offlineResult
          : null,
    ),
    supabaseConfiguredProvider.overrideWithValue(supabaseReady),
    if (authRepo != null) authRepositoryProvider.overrideWithValue(authRepo),
    if (cloudSaveRepo != null)
      cloudSaveRepositoryProvider.overrideWithValue(cloudSaveRepo),
    if (leaderboardRepo != null)
      leaderboardRepositoryProvider.overrideWithValue(leaderboardRepo),
  ];

  runApp(ProviderScope(overrides: overrides, child: const ChaiEmpireApp()));
}
