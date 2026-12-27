/// Supported external OAuth identity providers.
///
/// Sign in with Apple can be added for iOS App Store release (Guideline 4.8).
enum AuthIdentityProvider { google, discord }

/// Lightweight snapshot of a signed-in non-anonymous user.
final class AuthUser {
  const AuthUser({
    required this.userId,
    this.linkedProviders = const <AuthIdentityProvider>{},
    this.email,
  });

  final String userId;
  final Set<AuthIdentityProvider> linkedProviders;
  final String? email;

  bool isLinked(AuthIdentityProvider provider) =>
      linkedProviders.contains(provider);
}

enum SignInStatus { signedIn, pendingOAuth, offline, failed }

final class SignInResult {
  const SignInResult({
    required this.status,
    required this.provider,
    this.user,
    this.message,
  });

  final SignInStatus status;
  final AuthIdentityProvider provider;
  final AuthUser? user;
  final String? message;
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

/// Abstract authentication repository decoupling the game from Supabase Auth.
///
/// Anonymous sign-in is intentionally unsupported; cloud features require a
/// real Google or Discord account.
abstract interface class AuthRepository {
  AuthUser? get currentUser;

  Stream<AuthUser?> get currentUserStream;

  Future<SignInResult> signInWithGoogle();

  Future<SignInResult> signInWithDiscord();

  /// Links [provider] to the currently signed-in account (`linkIdentity`).
  Future<LinkIdentityResult> linkIdentity(AuthIdentityProvider provider);

  /// Switches to an existing account bound to [provider] (used when linking
  /// detects that the identity is already associated with another user).
  Future<AuthUser?> switchAccount(AuthIdentityProvider provider);

  /// Invokes the server-side `delete-account` Edge Function to permanently
  /// delete the user and cascade-remove synced rows.
  Future<DeleteAccountResult> deleteAccount();

  Future<void> signOut();

  void dispose();
}
