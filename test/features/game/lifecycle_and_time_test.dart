import 'package:chai_tycoon/app/app.dart';
import 'package:chai_tycoon/core/constants/app_constants.dart';
import 'package:chai_tycoon/core/providers/clock_provider.dart';
import 'package:chai_tycoon/core/providers/service_providers.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/game/presentation/game_controller.dart';
import 'package:chai_tycoon/features/game/presentation/game_providers.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_catalog.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime.utc(2026, 1, 1, 12, 0);

  group('Phase 4 time, lifecycle, and offline handling', () {
    test('tick dt uses monotonic elapsed and clamps single tick to 1.0s even if wall clock jumps', () {
      final clock = FakeClock(start);
      final storage = MemoryStorageService();
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          storageServiceProvider.overrideWithValue(storage),
          initialGameStateProvider.overrideWithValue(
            GameState.initial(now: start).copyWith(
              upgradeLevels: const {UpgradeCatalog.betterStoveId: 10}, // 10 CPS
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(gameControllerProvider.notifier);

      // Wall clock jumps backwards 1 hour, then monotonic advances 500ms.
      clock.setNow(start.subtract(const Duration(hours: 1)));
      clock.advanceMonotonic(const Duration(milliseconds: 500));
      controller.tickNow();
      expect(container.read(coinsProvider), closeTo(5.0, 1e-9));

      // Wall clock jumps forward 10 hours without monotonic progress -> 0 tick coins.
      clock.setNow(start.add(const Duration(hours: 10)));
      controller.tickNow();
      expect(container.read(coinsProvider), closeTo(5.0, 1e-9));

      // Single tick with 5s monotonic delta is clamped to 1.0s (10 coins).
      clock.advanceMonotonic(const Duration(seconds: 5));
      controller.tickNow();
      expect(container.read(coinsProvider), closeTo(15.0, 1e-9));
    });

    test(
      'saveNow persists lastSavedAt without emitting a new GameState',
      () async {
        final clock = FakeClock(start);
        final storage = MemoryStorageService();
        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(clock),
            storageServiceProvider.overrideWithValue(storage),
          ],
        );
        addTearDown(container.dispose);

        var emissions = 0;
        container.listen<GameState>(
          gameControllerProvider,
          (_, _) => emissions++,
        );
        final controller = container.read(gameControllerProvider.notifier);

        clock.advance(const Duration(seconds: 10));
        await controller.saveNow();

        expect(emissions, 0);
        final loaded = await container
            .read(gameSaveRepositoryProvider)
            .load(fallbackNow: clock.now());
        expect(loaded, isNotNull);
        expect(loaded!.lastSavedAt, start.add(const Duration(seconds: 10)));
      },
    );

    test('background pauses timers & saves; resume applies capped offline CPS and sets pendingOfflineBonus', () async {
      final clock = FakeClock(start);
      final storage = MemoryStorageService();
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          storageServiceProvider.overrideWithValue(storage),
          initialGameStateProvider.overrideWithValue(
            GameState.initial(now: start).copyWith(
              upgradeLevels: const {
                UpgradeCatalog.betterStoveId: 10,
              }, // 10 base CPS
              boostExpiresAt: start.add(const Duration(minutes: 10)),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(gameControllerProvider.notifier);
      expect(controller.areTimersActive, isTrue);

      controller.handleAppBackgrounded();
      expect(controller.areTimersActive, isFalse);

      // Flush microtask for unawaited saveNow.
      await Future<void>.delayed(Duration.zero);
      final savedOnPause = await container
          .read(gameSaveRepositoryProvider)
          .load(fallbackNow: clock.now());
      expect(savedOnPause, isNotNull);

      // Away 5 minutes (> 60s threshold). Must use offline CPS (10, not 20 boosted).
      clock.advance(const Duration(minutes: 5));
      final result = controller.handleAppResumed();

      expect(controller.areTimersActive, isTrue);
      expect(result, isNotNull);
      expect(result!.shouldShowDialog, isTrue);
      expect(result.earnedCoins, closeTo(10.0 * 300, 1e-9));
      expect(controller.pendingOfflineBonus, closeTo(3000.0, 1e-9));
      expect(container.read(coinsProvider), closeTo(3000.0, 1e-9));
      expect(container.read(pendingOfflineEarningsProvider), isNotNull);
    });

    test('resume ignores backwards wall clock and caps forward jump at maxOfflineDuration', () {
      final clock = FakeClock(start);
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          storageServiceProvider.overrideWithValue(MemoryStorageService()),
          initialGameStateProvider.overrideWithValue(
            GameState.initial(now: start).copyWith(
              upgradeLevels: const {UpgradeCatalog.betterStoveId: 2}, // 2 CPS
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(gameControllerProvider.notifier);

      // Backwards clock jump while backgrounded.
      controller.handleAppBackgrounded();
      clock.setNow(start.subtract(const Duration(hours: 2)));
      final backwardResult = controller.handleAppResumed();
      expect(backwardResult, isNull);
      expect(container.read(coinsProvider), 0.0);
      expect(controller.pendingOfflineBonus, isNull);

      // Forward clock jump of 24h while backgrounded -> capped at 8h.
      clock.setNow(start);
      controller.handleAppBackgrounded();
      clock.advance(const Duration(hours: 24));
      final cappedResult = controller.handleAppResumed();
      expect(cappedResult, isNotNull);
      expect(cappedResult!.cappedDuration, AppConstants.maxOfflineDuration);
      expect(
        cappedResult.earnedCoins,
        closeTo(2.0 * AppConstants.maxOfflineDuration.inSeconds, 1e-9),
      );
      expect(
        container.read(coinsProvider),
        closeTo(2.0 * AppConstants.maxOfflineDuration.inSeconds, 1e-9),
      );
    });

    test('resume below minOfflineDialogThreshold applies coins silently without dialog or pending bonus', () {
      final clock = FakeClock(start);
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(clock),
          storageServiceProvider.overrideWithValue(MemoryStorageService()),
          initialGameStateProvider.overrideWithValue(
            GameState.initial(
              now: start,
            ).copyWith(upgradeLevels: const {UpgradeCatalog.betterStoveId: 4}),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(gameControllerProvider.notifier);
      controller.handleAppBackgrounded();
      clock.advance(const Duration(seconds: 30));
      final result = controller.handleAppResumed();

      expect(result, isNotNull);
      expect(result!.shouldShowDialog, isFalse);
      expect(result.earnedCoins, closeTo(120.0, 1e-9));
      expect(container.read(coinsProvider), closeTo(120.0, 1e-9));
      expect(controller.pendingOfflineBonus, isNull);
      expect(container.read(pendingOfflineEarningsProvider), isNull);
    });

    testWidgets(
      'ChaiEmpireApp AppLifecycleListener saves on pause and shows Welcome Back on resume',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final clock = FakeClock(start);
        final storage = MemoryStorageService();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clockProvider.overrideWithValue(clock),
              storageServiceProvider.overrideWithValue(storage),
              initialGameStateProvider.overrideWithValue(
                GameState.initial(now: start).copyWith(
                  upgradeLevels: const {UpgradeCatalog.betterStoveId: 10},
                ),
              ),
            ],
            child: const ChaiEmpireApp(),
          ),
        );
        await tester.pumpAndSettle();

        // Transition to paused through Flutter's lifecycle state machine -> saves and stops timers.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();

        // Advance wall clock by 5 minutes and resume -> Welcome Back dialog appears.
        clock.advance(const Duration(minutes: 5));
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(find.text('Welcome Back!'), findsOneWidget);
        expect(find.text('Away for 5m'), findsOneWidget);
        expect(find.text('+ 3K'), findsOneWidget);

        await tester.tap(find.text('Claim 3K'));
        await tester.pumpAndSettle();
        expect(find.text('Welcome Back!'), findsNothing);
      },
    );
  });
}
