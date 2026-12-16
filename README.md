# Chai Empire (`chai_tycoon`)

An offline idle/clicker Flutter game where a street chai stall grows into a global chain across Mumbai, London, and New York.

## Architecture Overview

The codebase follows a strict **feature-first** layered structure under `lib/`:

- `lib/app/`: Composition root (`bootstrap.dart`, `app.dart`, `router.dart`). Wires platform services, lifecycle persistence (`AppLifecycleListener`), and the 4-tab `GoRouter` shell (`Stall`, `Upgrades`, `Franchise`, `Awards`). Dialogs and bottom sheets (`Welcome Back`, `Boosts & Shop`, `Settings`) use imperative `showDialog` / `showModalBottomSheet` rather than router routes.
- `lib/core/`: Shared, feature-agnostic infrastructure:
  - `constants/`: Tuning constants, Google test ad unit IDs, and storage keys.
  - `theme/`: Brand colors, `Baloo 2` + `Inter` typography, and Material 3 `AppTheme`.
  - `utils/`: `Clock` (`SystemClock` / `FakeClock`), `NumberFormatter`, and `DurationFormatter`.
  - `services/`: Abstract interfaces with real/stub plugin adapters and deterministic fakes for `storage`, `ads`, `purchases`, `audio`, `haptics`, `analytics`, and `notifications`.
  - `providers/`: Root Riverpod providers for `Clock` and services.
- `lib/features/`: Feature modules (`game`, `stall`, `upgrades`, `offline_earnings`, `franchise`, `achievements`, `boosts`, `settings`, `shell`), split into `data/`, `domain/`, and `presentation/` only when needed.

## Dependency & State Rules

1. **Pure Dart `domain/`**: Every `domain/` directory is pure Dart (no `package:flutter/*` or `flutter_riverpod` imports) so simulation rules, upgrade pricing, prestige formulas, and offline math remain 100% unit-testable.
2. **No cross-feature `presentation/` imports**: Features never import another feature's `presentation/` layer. Features may depend only on `core/` and `features/game/`. Only `lib/app/` composes feature screens and overlay callbacks together.
3. **Single State Mutator**: `GameState` is immutable (`copyWith`, `toJson`, `fromJson`, `schemaVersion`) and is mutated exclusively by `GameController` (`Notifier<GameState>` in `features/game/presentation/`).
4. **Transient State Isolation**: Tap combo (`0..10`) lives in `comboProvider` outside `GameState` so rapid taps and decay never emit full `GameState` snapshots. UI reads slices via `select`-based providers (`coinsProvider`, `cpsProvider`, `boostRemainingProvider`, `canAffordProvider`).
5. **Injectable Time & Persistence**: All timestamps (`lastSavedAt`, `boostExpiresAt`) come from `clockProvider`. The 10 Hz tick loop updates state in memory; persistence runs every 10 seconds and on app `pause`/`detach`.
