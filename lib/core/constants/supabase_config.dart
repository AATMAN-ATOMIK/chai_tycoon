/// Compile-time Supabase configuration read exclusively from `--dart-define`.
///
/// Never embed `SUPABASE_SERVICE_ROLE_KEY` in the client app.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Optional deep-link redirect URI for OAuth account linking on mobile.
  static const String oauthRedirectUrl = String.fromEnvironment(
    'SUPABASE_OAUTH_REDIRECT_URL',
    defaultValue: 'io.chaiempire.app://login-callback',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;

  /// Network timeout applied to auth, database, and edge-function calls.
  static const Duration requestTimeout = Duration(seconds: 10);

  /// Minimum interval between automatic periodic cloud pushes while playing.
  static const Duration periodicSyncInterval = Duration(minutes: 5);

  /// Minimum interval between automatic leaderboard score submissions.
  static const Duration leaderboardSubmitInterval = Duration(minutes: 3);

  /// Base and cap durations for exponential backoff after failed cloud syncs.
  static const Duration initialBackoff = Duration(seconds: 5);
  static const Duration maxBackoff = Duration(minutes: 5);
}
