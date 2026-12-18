/// Supported external OAuth identity providers for account linking.
enum AuthIdentityProvider { google, apple }

/// Lightweight snapshot of the current authentication session.
final class AuthSessionInfo {
  const AuthSessionInfo({
    required this.userId,
    required this.isAnonymous,
    this.linkedProviders = const <AuthIdentityProvider>{},
    this.email,
  });

  final String userId;
  final bool isAnonymous;
  final Set<AuthIdentityProvider> linkedProviders;
  final String? email;

  bool isLinked(AuthIdentityProvider provider) =>
      linkedProviders.contains(provider);
}

enum LinkIdentityStatus {
  linked,
  pendingOAuth,
  alreadyLinkedToAnotherUser,
  offline,
  failed,
}

final class LinkIdentityResult {
  const LinkIdentityResult({
    required this.status,
    required this.provider,
    this.message,
  });

  final LinkIdentityStatus status;
  final AuthIdentityProvider provider;
  final String? message;
}

final class DeleteAccountResult {
  const DeleteAccountResult({required this.deleted, this.message});

  final bool deleted;
  final String? message;
}

/// Abstract authentication layer decoupling the game from Supabase Auth.
abstract interface class AuthService {
  AuthSessionInfo? get currentSession;

  Stream<AuthSessionInfo?> get onSessionChanged;

  /// Ensures an active session exists by signing in anonymously if needed.
  ///
  /// Must never throw or block app startup on network/auth failure.
  Future<AuthSessionInfo?> ensureAnonymousSession();

  /// Links [provider] to the current account so progress survives reinstall.
  Future<LinkIdentityResult> linkIdentity(AuthIdentityProvider provider);

  /// Signs in to an existing account linked to [provider] (used when linking
  /// reports that the identity is already bound to another user).
  Future<AuthSessionInfo?> signInWithProvider(AuthIdentityProvider provider);

  /// Invokes the server-side `delete-account` Edge Function to permanently
  /// remove the auth user and cascade-delete associated cloud data.
  Future<DeleteAccountResult> deleteAccount();

  Future<void> signOut();

  void dispose();
}
