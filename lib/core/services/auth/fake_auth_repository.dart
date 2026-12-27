import 'dart:async';

import 'auth_repository.dart';

/// Deterministic in-memory [AuthRepository] for tests and offline/local-only runs.
final class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    AuthUser? initialUser,
    this.enabled = true,
    this.offline = false,
    this.shouldFailSignIn = false,
    this.shouldFailDelete = false,
    Set<AuthIdentityProvider>? alreadyLinkedProviders,
    Map<AuthIdentityProvider, String>? providerUserIds,
  }) : _user = initialUser,
       alreadyLinkedProviders =
           alreadyLinkedProviders ?? <AuthIdentityProvider>{},
       providerUserIds = providerUserIds ?? <AuthIdentityProvider, String>{};

  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();

  AuthUser? _user;
  bool enabled;
  bool offline;
  bool shouldFailSignIn;
  bool shouldFailDelete;
  final Set<AuthIdentityProvider> alreadyLinkedProviders;
  final Map<AuthIdentityProvider, String> providerUserIds;

  final List<AuthIdentityProvider> signInCalls = <AuthIdentityProvider>[];
  final List<AuthIdentityProvider> linkCalls = <AuthIdentityProvider>[];
  final List<AuthIdentityProvider> switchCalls = <AuthIdentityProvider>[];
  int signOutCalls = 0;
  int deleteAccountCalls = 0;

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> get currentUserStream => _controller.stream;

  void _setUser(AuthUser? next) {
    _user = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  /// Helper to simulate an incoming OAuth session change in tests.
  void emitUser(AuthUser? next) => _setUser(next);

  @override
  Future<SignInResult> signInWithGoogle() =>
      _signIn(AuthIdentityProvider.google);

  @override
  Future<SignInResult> signInWithDiscord() =>
      _signIn(AuthIdentityProvider.discord);

  Future<SignInResult> _signIn(AuthIdentityProvider provider) async {
    signInCalls.add(provider);
    if (!enabled) {
      return SignInResult(
        status: SignInStatus.failed,
        provider: provider,
        message: 'Cloud sign-in is not configured.',
      );
    }
    if (offline) {
      return SignInResult(
        status: SignInStatus.offline,
        provider: provider,
        message: 'You are offline.',
      );
    }
    if (shouldFailSignIn) {
      return SignInResult(
        status: SignInStatus.failed,
        provider: provider,
        message: 'Sign-in failed.',
      );
    }
    final userId = providerUserIds[provider] ?? '${provider.name}-user-1';
    final next = AuthUser(
      userId: userId,
      linkedProviders: <AuthIdentityProvider>{provider},
      email: '${provider.name}@example.com',
    );
    _setUser(next);
    return SignInResult(
      status: SignInStatus.signedIn,
      provider: provider,
      user: next,
    );
  }

  @override
  Future<LinkIdentityResult> linkIdentity(AuthIdentityProvider provider) async {
    linkCalls.add(provider);
    if (!enabled) {
      return LinkIdentityResult(
        status: LinkIdentityStatus.failed,
        provider: provider,
        message: 'Cloud account service is not configured.',
      );
    }
    if (offline) {
      return LinkIdentityResult(
        status: LinkIdentityStatus.offline,
        provider: provider,
        message: 'You are offline.',
      );
    }
    if (_user == null) {
      return LinkIdentityResult(
        status: LinkIdentityStatus.failed,
        provider: provider,
        message: 'Sign in required before linking an account.',
      );
    }
    if (alreadyLinkedProviders.contains(provider)) {
      return LinkIdentityResult(
        status: LinkIdentityStatus.alreadyLinkedToAnotherUser,
        provider: provider,
        message: 'This identity is already linked to another account.',
      );
    }

    final updated = AuthUser(
      userId: _user!.userId,
      linkedProviders: <AuthIdentityProvider>{
        ..._user!.linkedProviders,
        provider,
      },
      email: _user!.email,
    );
    _setUser(updated);
    return LinkIdentityResult(
      status: LinkIdentityStatus.linked,
      provider: provider,
    );
  }

  @override
  Future<AuthUser?> switchAccount(AuthIdentityProvider provider) async {
    switchCalls.add(provider);
    if (!enabled || offline || shouldFailSignIn) return null;
    final userId = providerUserIds[provider] ?? 'existing-${provider.name}';
    final next = AuthUser(
      userId: userId,
      linkedProviders: <AuthIdentityProvider>{provider},
      email: '${provider.name}@example.com',
    );
    _setUser(next);
    return next;
  }

  @override
  Future<DeleteAccountResult> deleteAccount() async {
    deleteAccountCalls++;
    if (!enabled) {
      return const DeleteAccountResult(
        deleted: false,
        message: 'Cloud account service is not configured.',
      );
    }
    if (offline) {
      return const DeleteAccountResult(
        deleted: false,
        message: 'Cannot delete account while offline.',
      );
    }
    if (shouldFailDelete || _user == null) {
      return const DeleteAccountResult(
        deleted: false,
        message: 'Account deletion failed.',
      );
    }
    _setUser(null);
    return const DeleteAccountResult(deleted: true);
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _setUser(null);
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}
