import 'package:chai_tycoon/features/cloud_save/domain/save_conflict_resolver.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final earlier = DateTime.utc(2025, 1, 1);
  final later = DateTime.utc(2030, 1, 1);

  GameState makeState({
    required DateTime savedAt,
    int franchiseCount = 0,
    double totalCoinsForPrestige = 0,
    double coins = 0,
    int totalTaps = 0,
    int totalUpgradesBought = 0,
    Set<String> claimedAchievementIds = const <String>{},
    bool isPro = false,
  }) {
    return GameState.initial(now: savedAt).copyWith(
      franchiseCount: franchiseCount,
      totalCoinsForPrestige: totalCoinsForPrestige,
      coins: coins,
      totalTaps: totalTaps,
      totalUpgradesBought: totalUpgradesBought,
      claimedAchievementIds: claimedAchievementIds,
      isPro: isPro,
      lastSavedAt: savedAt,
    );
  }

  group('SaveConflictResolver', () {
    test(
      'higher franchiseCount wins automatically even if device clock is older',
      () {
        final local = makeState(
          savedAt: earlier,
          franchiseCount: 3,
          totalCoinsForPrestige: 5000,
        );
        final remote = makeState(
          savedAt: later,
          franchiseCount: 1,
          totalCoinsForPrestige: 4000,
        );

        final decision = SaveConflictResolver.resolve(
          local: local,
          remote: remote,
        );
        expect(decision.outcome, CloudConflictOutcome.useLocal);
      },
    );

    test('remote higher franchiseCount wins automatically ignoring newer local clock', () {
      final local = makeState(
        savedAt: later,
        franchiseCount: 0,
        totalCoinsForPrestige: 1000,
      );
      final remote = makeState(
        savedAt: earlier,
        franchiseCount: 2,
        totalCoinsForPrestige: 50000,
      );

      final decision = SaveConflictResolver.resolve(
        local: local,
        remote: remote,
      );
      expect(decision.outcome, CloudConflictOutcome.useRemote);
    });

    test('equal franchiseCount compares lifetime coins for prestige', () {
      final local = makeState(
        savedAt: earlier,
        franchiseCount: 1,
        totalCoinsForPrestige: 200000,
      );
      final remote = makeState(
        savedAt: later,
        franchiseCount: 1,
        totalCoinsForPrestige: 100000,
      );

      final decision = SaveConflictResolver.resolve(
        local: local,
        remote: remote,
      );
      expect(decision.outcome, CloudConflictOutcome.useLocal);
    });

    test('diverging claimed achievements trigger user choice dialog', () {
      final local = makeState(
        savedAt: later,
        franchiseCount: 2,
        totalCoinsForPrestige: 500000,
        claimedAchievementIds: {'first_pour'},
      );
      final remote = makeState(
        savedAt: earlier,
        franchiseCount: 1,
        totalCoinsForPrestige: 100000,
        claimedAchievementIds: {'gear_up'},
      );

      final decision = SaveConflictResolver.resolve(
        local: local,
        remote: remote,
      );
      expect(decision.outcome, CloudConflictOutcome.needsUserChoice);
    });

    test('close prestige coins with diverging taps trigger user choice', () {
      final local = makeState(
        savedAt: later,
        franchiseCount: 1,
        totalCoinsForPrestige: 10200,
        totalTaps: 400,
      );
      final remote = makeState(
        savedAt: earlier,
        franchiseCount: 1,
        totalCoinsForPrestige: 10000,
        totalTaps: 500,
      );

      final decision = SaveConflictResolver.resolve(
        local: local,
        remote: remote,
      );
      expect(decision.outcome, CloudConflictOutcome.needsUserChoice);
    });

    test(
      'trailing franchise save with extra unique achievements asks user',
      () {
        final local = makeState(
          savedAt: earlier,
          franchiseCount: 2,
          totalCoinsForPrestige: 100000,
        );
        final remote = makeState(
          savedAt: later,
          franchiseCount: 1,
          totalCoinsForPrestige: 90000,
          claimedAchievementIds: {'tap_master'},
        );

        final decision = SaveConflictResolver.resolve(
          local: local,
          remote: remote,
        );
        expect(decision.outcome, CloudConflictOutcome.needsUserChoice);
      },
    );

    test('identical progress resolves cleanly without prompting', () {
      final local = makeState(
        savedAt: earlier,
        franchiseCount: 1,
        totalCoinsForPrestige: 5000,
        coins: 200,
        totalTaps: 42,
        isPro: false,
      );
      final remote = makeState(
        savedAt: later,
        franchiseCount: 1,
        totalCoinsForPrestige: 5000,
        coins: 200,
        totalTaps: 42,
        isPro: true,
      );

      final decision = SaveConflictResolver.resolve(
        local: local,
        remote: remote,
      );
      expect(decision.outcome, CloudConflictOutcome.useLocal);
    });
  });
}
