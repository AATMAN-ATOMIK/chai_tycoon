import 'dart:math' as math;

import 'package:chai_tycoon/core/constants/app_constants.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:chai_tycoon/core/utils/duration_formatter.dart';
import 'package:chai_tycoon/core/utils/number_formatter.dart';
import 'package:chai_tycoon/features/franchise/domain/franchise_perk.dart';
import 'package:chai_tycoon/features/franchise/domain/prestige_formula.dart';
import 'package:chai_tycoon/features/game/domain/game_engine.dart';
import 'package:chai_tycoon/features/game/domain/game_state.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_calculator.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_catalog.dart';
import 'package:chai_tycoon/features/upgrades/domain/upgrade_definition.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

const int _tapsPerSecond = 3;

UpgradeDefinition? _pickBestUpgrade(
  GameState state,
  double baseCps,
  double baseTap,
  double permMult,
) {
  const comboMult =
      1.0 + AppConstants.maxCombo * AppConstants.comboBonusPerStack;
  final currentIncome =
      (baseCps + _tapsPerSecond * baseTap * comboMult) * permMult;
  UpgradeDefinition? bestDef;
  var bestScore = -1.0;

  for (final def in UpgradeCatalog.all) {
    final level = state.upgradeLevel(def.id);
    if (def.isMaxed(level)) continue;

    final cost = UpgradeCalculator.singleLevelCost(def, level);
    if (!cost.isFinite || cost <= 0) continue;

    final double deltaIncome;
    switch (def.effectType) {
      case UpgradeEffectType.cps:
        deltaIncome = def.effectPerLevel * permMult;
      case UpgradeEffectType.tap:
        deltaIncome =
            _tapsPerSecond * def.effectPerLevel * permMult * comboMult;
      case UpgradeEffectType.incomeMultiplier:
        deltaIncome =
            currentIncome *
            (def.effectPerLevel / (1.0 + def.effectPerLevel * level));
    }
    final score = deltaIncome / cost;

    if (score > bestScore) {
      bestScore = score;
      bestDef = def;
    }
  }
  return bestDef;
}

GameState _buyBestGreedy(
  GameState state,
  double baseCps,
  double baseTap,
  double permMult,
) {
  var current = state;
  var curBaseCps = baseCps;
  var curBaseTap = baseTap;
  var curPermMult = permMult;
  for (var buys = 0; buys < 50; buys++) {
    final best = _pickBestUpgrade(current, curBaseCps, curBaseTap, curPermMult);
    if (best == null) break;

    final cost = UpgradeCalculator.singleLevelCost(
      best,
      current.upgradeLevel(best.id),
    );
    if (!cost.isFinite || current.coins < cost) break;

    final next = GameEngine.buyUpgrade(
      current,
      upgradeId: best.id,
      mode: BuyMode.x1,
    );
    if (identical(next, current)) break;
    current = next;
    curBaseCps = GameEngine.calculateBaseCps(current);
    curBaseTap = GameEngine.calculateBaseTapCoins(current);
    curPermMult = GameEngine.calculatePermanentMultiplier(current);
  }
  return current;
}

GameState _buyPerksGreedy(GameState state) {
  var current = state;
  final quickStart = FranchisePerkCatalog.quickStart;
  if (current.perkLevel(quickStart.id) == 0 &&
      current.unspentFranchisePoints >= quickStart.costAtLevel(0)) {
    current = GameEngine.buyFranchisePerk(current, perkId: quickStart.id);
  }
  final kettle = FranchisePerkCatalog.goldenKettle;
  while (current.unspentFranchisePoints >=
      kettle.costAtLevel(current.perkLevel(kettle.id))) {
    final next = GameEngine.buyFranchisePerk(current, perkId: kettle.id);
    if (identical(next, current)) break;
    current = next;
  }
  return current;
}

({
  GameState finalState,
  Map<double, Duration> milestoneTimes,
  Duration? firstFranchiseAt,
})
_runGreedySimulation({required Duration budget, double? resetThresholdCoins}) {
  final clock = FakeClock(DateTime.utc(2026, 1, 1, 12, 0));
  var state = GameState.initial(now: clock.now());
  final milestones = <double>[1e6, 1e7, 1e8, 1e9, 1e10];
  final milestoneTimes = <double, Duration>{};
  Duration? firstFranchiseAt;

  final totalSeconds = budget.inSeconds;
  var baseCps = GameEngine.calculateBaseCps(state);
  var baseTap = GameEngine.calculateBaseTapCoins(state);
  var permMult = GameEngine.calculatePermanentMultiplier(state);

  for (var sec = 1; sec <= totalSeconds; sec++) {
    clock.advance(const Duration(seconds: 1));
    final now = clock.now();

    state = GameEngine.tick(
      state,
      dtSeconds: 1.0,
      now: now,
      baseCps: baseCps,
      permanentMultiplier: permMult,
    );
    for (var t = 0; t < _tapsPerSecond; t++) {
      state = GameEngine.tap(
        state,
        now: now,
        combo: AppConstants.maxCombo,
        baseTapCoins: baseTap,
        permanentMultiplier: permMult,
      );
    }

    final beforeUpgrades = state;
    state = _buyBestGreedy(state, baseCps, baseTap, permMult);
    if (!identical(state, beforeUpgrades)) {
      baseCps = GameEngine.calculateBaseCps(state);
      baseTap = GameEngine.calculateBaseTapCoins(state);
      permMult = GameEngine.calculatePermanentMultiplier(state);
    }

    final elapsed = Duration(seconds: sec);
    for (final m in milestones) {
      if (!milestoneTimes.containsKey(m) && state.totalCoinsForPrestige >= m) {
        milestoneTimes[m] = elapsed;
      }
    }

    if (firstFranchiseAt == null &&
        PrestigeFormula.calculateEarnablePoints(
              state.totalCoinsForPrestige,
              state.totalFranchisePoints,
            ) >
            0) {
      firstFranchiseAt = elapsed;
    }

    if (resetThresholdCoins != null &&
        state.totalCoinsThisRun >= resetThresholdCoins &&
        PrestigeFormula.calculateEarnablePoints(
              state.totalCoinsForPrestige,
              state.totalFranchisePoints,
            ) >
            0) {
      state = GameEngine.performFranchise(state, now: now);
      state = _buyPerksGreedy(state);
      baseCps = GameEngine.calculateBaseCps(state);
      baseTap = GameEngine.calculateBaseTapCoins(state);
      permMult = GameEngine.calculatePermanentMultiplier(state);
    }
  }

  return (
    finalState: state,
    milestoneTimes: milestoneTimes,
    firstFranchiseAt: firstFranchiseAt,
  );
}

void main() {
  test('headless economy pacing & prestige strategy simulation', () {
    final pacingRun = _runGreedySimulation(budget: const Duration(hours: 24));

    debugPrint(
      '=== Chai Empire Headless Economy Pacing (24h Greedy Bot, 3 taps/s max combo) ===',
    );
    debugPrint(
      'First franchise unlock (1e6 prestige coins): '
      '${pacingRun.firstFranchiseAt != null ? DurationFormatter.formatElapsed(pacingRun.firstFranchiseAt!) : "not reached"}',
    );
    for (final entry in pacingRun.milestoneTimes.entries) {
      debugPrint(
        'Milestone ${NumberFormatter.format(entry.key).padRight(6)} -> '
        '${DurationFormatter.formatElapsed(entry.value)}',
      );
    }
    debugPrint(
      '24h totals: lifetime=${NumberFormatter.format(pacingRun.finalState.totalCoinsForPrestige)}, '
      'CPS=${NumberFormatter.format(GameEngine.calculateOfflineCps(pacingRun.finalState))}/s, '
      'earnableFP=${PrestigeFormula.calculateEarnablePoints(pacingRun.finalState.totalCoinsForPrestige, pacingRun.finalState.totalFranchisePoints)}',
    );

    // Sanity checks on single-run milestone reachability.
    expect(pacingRun.firstFranchiseAt, isNotNull);
    expect(pacingRun.milestoneTimes.containsKey(1e6), isTrue);
    expect(pacingRun.milestoneTimes.containsKey(1e10), isTrue);

    // 4-hour prestige strategy comparison.
    const budget4h = Duration(hours: 4);
    final reset1e6 = _runGreedySimulation(
      budget: budget4h,
      resetThresholdCoins: 1e6,
    );
    final reset1e7 = _runGreedySimulation(
      budget: budget4h,
      resetThresholdCoins: 1e7,
    );
    final reset1e8 = _runGreedySimulation(
      budget: budget4h,
      resetThresholdCoins: 1e8,
    );
    final noReset = _runGreedySimulation(budget: budget4h);

    int effectiveTotalFp(GameState s) =>
        s.totalFranchisePoints +
        PrestigeFormula.calculateEarnablePoints(
          s.totalCoinsForPrestige,
          s.totalFranchisePoints,
        );

    final fp1e6 = effectiveTotalFp(reset1e6.finalState);
    final fp1e7 = effectiveTotalFp(reset1e7.finalState);
    final fp1e8 = effectiveTotalFp(reset1e8.finalState);
    final fpNoReset = effectiveTotalFp(noReset.finalState);

    debugPrint('=== 4h Prestige Strategy Comparison ===');
    debugPrint(
      'Reset @ 1e6 : resets=${reset1e6.finalState.franchiseCount}, '
      'totalFP=$fp1e6, lifetime=${NumberFormatter.format(reset1e6.finalState.totalCoinsForPrestige)}',
    );
    debugPrint(
      'Reset @ 1e7 : resets=${reset1e7.finalState.franchiseCount}, '
      'totalFP=$fp1e7, lifetime=${NumberFormatter.format(reset1e7.finalState.totalCoinsForPrestige)}',
    );
    debugPrint(
      'Reset @ 1e8 : resets=${reset1e8.finalState.franchiseCount}, '
      'totalFP=$fp1e8, lifetime=${NumberFormatter.format(reset1e8.finalState.totalCoinsForPrestige)}',
    );
    debugPrint(
      'Wait (no rst): resets=${noReset.finalState.franchiseCount}, '
      'totalFP=$fpNoReset, lifetime=${NumberFormatter.format(noReset.finalState.totalCoinsForPrestige)}',
    );

    final bestWaitingFp = math.max(fp1e7, math.max(fp1e8, fpNoReset));
    expect(fp1e6, lessThanOrEqualTo(bestWaitingFp * 2));
  });
}
