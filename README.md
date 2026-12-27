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

## Supabase Backend Setup (Phase 1b — Google + Discord OAuth)

The game remains fully playable offline and without an account. Cloud backup/sync and leaderboards require a signed-in non-anonymous **Google** or **Discord** account.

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

1. **Disable Anonymous Sign-ins**: In **Authentication → Sign In / Providers**, keep **Allow anonymous sign-ins** **OFF** (`"enable_anonymous_sign_ins": false` in `supabase/supabase/config.jsonc`).
2. **Enable Manual Linking**: Enable **Manual Linking** (`"enable_manual_linking": true`) so signed-in users can link Google ↔ Discord from Settings.
3. **Allow-list Mobile Redirect URL**: Under **Authentication → URL Configuration → Redirect URLs**, add:
   - `io.chaiempire.app://login-callback`
4. **Configure Google provider**:
   - Create OAuth client IDs in Google Cloud Console (Web client ID for Supabase, plus Android SHA-1 and iOS Bundle ID clients).
   - Enable **Google** in Supabase Auth and paste the Web **Client ID** and **Client Secret**.
   - Add Supabase's callback URL (`https://YOUR_PROJECT.supabase.co/auth/v1/callback`) as an authorized redirect URI in Google Cloud.
5. **Configure Discord provider**:
   - Create an application in the [Discord Developer Portal](https://discord.com/developers/applications).
   - Under **OAuth2 → Redirects**, add `https://YOUR_PROJECT.supabase.co/auth/v1/callback`.
   - Enable **Discord** in Supabase Auth and paste the **Client ID** and **Client Secret**.
6. **iOS App Store note (Sign in with Apple)**: Apple App Store Review Guideline 4.8 requires offering **Sign in with Apple** whenever an app provides third-party social login (Google/Discord) on iOS. Add Sign in with Apple before submitting an iOS release.

### 3. Mobile deep-link configuration

The redirect scheme `io.chaiempire.app://login-callback` is configured in:
- Android: `android/app/src/main/AndroidManifest.xml` (`intent-filter` on `MainActivity`).
- iOS: `ios/Runner/Info.plist` (`CFBundleURLTypes` → `io.chaiempire.app`).

### 4. Apply database migrations

Run the Supabase CLI commands below from the repository's outer `supabase/` directory. The CLI reads migrations from `supabase/supabase/migrations/` and Edge Functions from `supabase/supabase/functions/` relative to the repository root.

```bash
cd supabase
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
```

### 5. Deploy Edge Functions

```bash
supabase functions deploy delete-account
```

`delete-account` uses `SUPABASE_SERVICE_ROLE_KEY` server-side only (automatically injected by Supabase Edge Functions) to delete the authenticated caller's `auth.users` row, cascading removal of `public.game_saves`, `public.profiles`, `public.leaderboard_scores`, and `public.anomalies`.

### 6. Auth & RLS Checklist

- [x] `enable_anonymous_sign_ins` is `false`; no client code calls `signInAnonymously()`.
- [x] `public.is_authenticated_non_anonymous()` rejects JWTs where `is_anonymous = true`.
- [x] `public.game_saves`: RLS restricts `SELECT`, `INSERT`, and `UPDATE` to non-anonymous `auth.uid() = user_id`; client `DELETE` is revoked.
- [x] `public.profiles`, `public.seasons`, `public.leaderboard_scores`: RLS restricts `SELECT` to non-anonymous authenticated users; all client writes are revoked.
- [x] `public.score_limits`, `public.anomalies`: RLS enabled; revoked from `anon` and `authenticated` (service role only).
- [x] `get_leaderboard`, `get_my_rank`, and `set_display_name` RPCs reject anonymous callers.
- [x] `submit-score` Edge Function rejects JWTs with `is_anonymous = true` (`403 Forbidden`).
- [x] `on_auth_user_created_profile` trigger creates default `Chai Seller #xxxx` profiles for non-anonymous users.
- [x] `is_pro_claimed` is informational only: the client **never** grants `isPro` from cloud data and re-verifies with the store purchase service.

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
