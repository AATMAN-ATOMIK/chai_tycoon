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

## Supabase Backend Setup (Phase 1)

The game remains fully playable offline and without an account. Supabase is used strictly as optional cloud backup/sync.

### 1. Environment variables (`--dart-define`)

Never commit or bundle `SUPABASE_SERVICE_ROLE_KEY` in the Flutter client. Pass only the project URL and anon/publishable key at build/run time:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY \
  --dart-define=SUPABASE_OAUTH_REDIRECT_URL=io.chaiempire.app://login-callback
```

Running without these defines starts the app in offline/local-only mode.

### 2. Dashboard configuration

1. **Anonymous sign-ins**: In the Supabase Dashboard, go to **Authentication → Providers / Sign In** and enable **Allow anonymous sign-ins**.
2. **Account linking (Google & Apple)**: Enable **Google** and **Apple** providers and configure your mobile OAuth redirect URI (`io.chaiempire.app://login-callback`).

### 3. Apply database migrations

Run the Supabase CLI commands below from the repository's outer `supabase/` directory. The CLI reads migrations from `supabase/supabase/migrations/` and Edge Functions from `supabase/supabase/functions/` relative to the repository root.

```bash
cd supabase
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
```

### 4. Deploy Edge Functions

```bash
supabase functions deploy delete-account
```

`delete-account` uses `SUPABASE_SERVICE_ROLE_KEY` server-side only (automatically injected by Supabase Edge Functions) to delete the authenticated caller's `auth.users` row, cascading removal of `public.game_saves`.

### 5. Cloud Save Security Notes

- `public.game_saves` enables RLS with `SELECT`, `INSERT`, and `UPDATE` restricted to `auth.uid() = user_id`.
- Client `DELETE` is revoked; account deletion goes exclusively through `delete-account`.
- `is_pro_claimed` is informational only: the client **never** grants `isPro` from cloud data and re-verifies with the store purchase service.

## Leaderboard Setup & Privacy (Phase 2)

### 1. Deploy `submit-score`

Run these commands from the outer `supabase/` directory.

```bash
supabase db push
supabase functions deploy submit-score
```

`submit-score` validates integer ranges, enforces per-user rate limits (`score_limits.min_submit_interval_seconds`, default 60 s), runs plausibility checks against elapsed server time, logs rejected attempts to `public.anomalies`, ensures scores never decrease within a season, and upserts with the service role key.

### 2. Season Rollover (`pg_cron`)

The Phase 2 migration seeds the permanent `all_time` board and the current weekly season (`YYYY-Www`). If `pg_cron` is enabled in your Supabase project, it schedules `public.rollover_season('weekly')` every Monday at 00:00 UTC (`0 0 * * 1`), keeping past seasons for history. To roll over monthly instead, update the cron schedule to `0 0 1 * *` calling `public.rollover_season('monthly')`.

### 3. Privacy Considerations

- **Public display names only**: Only `display_name` (default `Chai Seller #1234`, length- and profanity-filtered with uniqueness handling) and optional 2-letter `country` appear on leaderboards.
- **No personal data in scores**: `leaderboard_scores` stores only `season_id`, `user_id`, `lifetime_score` (`floor(log10(max(lifetime_coins, 1)) * 1000)`), `franchise_count`, and server `updated_at`. Emails, device IDs, and save payloads are never returned by `get_leaderboard` or `get_my_rank`.
- **No UUID leakage**: `get_leaderboard` returns `is_me boolean` instead of exposing other players' `user_id` values.
- **Deletion path**: Calling `delete-account` deletes the `auth.users` row, which cascades to remove `profiles`, `leaderboard_scores`, `anomalies`, and `game_saves`.
