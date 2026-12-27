# Repository Guidelines

## Project Structure & Module Organization

This is a feature-first Flutter game. Composition and routing live in `lib/app/`; shared infrastructure belongs in `lib/core/`. Product code is grouped under `lib/features/<feature>/`, with `domain/`, `data/`, and `presentation/` layers as needed. Keep domain code pure Dart and never import one feature's presentation layer from another. Platform runners use Flutter's standard top-level directories. Tests live in `test/`, artwork in `assets/`, and Supabase migrations and Edge Functions in `supabase/`.

## Build, Test, and Development Commands

- `flutter pub get` installs locked dependencies.
- `flutter run` launches the default connected target in offline/local-only mode.
- `flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...` enables cloud features locally.
- `flutter analyze` applies `flutter_lints` and catches type or import issues.
- `dart format .` formats Dart sources and tests.
- `flutter test` runs the complete unit and widget suite.
- `flutter test --coverage` produces `coverage/lcov.info` for review.
- `flutter build apk` creates an Android release artifact.

## Coding Style & Naming Conventions

Use Dart's standard two-space indentation and accept `dart format` output. Name files `snake_case.dart`, types `UpperCamelCase`, and members/providers `lowerCamelCase`. Prefer immutable state and `const` widgets where practical. `GameController` is the sole mutator of `GameState`; inject time and platform services through Riverpod providers. Keep reusable UI in `lib/core/widgets/` and feature-specific widgets beside their presentation code.

## Testing Guidelines

Use `flutter_test`; name files `*_test.dart` and group tests by behavior. Unit-test economy, migration, timing, and persistence logic with fake clocks and services. Add widget tests for visible UI behavior. No numeric coverage gate is configured, but behavior changes should include regression coverage. Run analysis and tests before submitting.

## Commit & Pull Request Guidelines

History follows Conventional Commits, especially `feat: ...`; use concise imperative subjects such as `fix: prevent duplicate offline rewards`. Keep commits focused. Pull requests should explain the behavior and architecture impact, link relevant issues, list verification commands, and include screenshots or recordings for UI changes. Call out schema, migration, or platform configuration changes explicitly.

## Security & Configuration

Never commit service-role keys or other secrets. The Flutter client may receive only Supabase URL, anonymous key, and OAuth redirect values through `--dart-define`. Keep privileged account deletion in the server-side Edge Function and preserve database row-level security.
