import 'dart:async';

import 'auth_service.dart';

/// Deterministic in-memory [AuthService] for tests and offline/unconfigured runs.
final class FakeAuthService implements AuthService {
  FakeAuthService({
    AuthSessionInfo? initialSession,
    this.enabled = true,
    this.offline = false,
    this.shouldFailSignIn = false,
    this.shouldFailDelete = false,
    Set<AuthIdentityProvider>? alreadyLinkedProviders,
    Map<AuthIdentityProvider, String>? existingProviderUserIds,
  }) : _session = initialSession,
       alreadyLinkedProviders =
           alreadyLinkedProviders ?? <AuthIdentityProvider>{},
       existingProviderUserIds =
           existingProviderUserIds ?? <AuthIdentityProvider, String>{};

  final StreamController<AuthSessionInfo?> _controller =
      StreamController<AuthSessionInfo?>.broadcast();

  AuthSessionInfo? _session;
  bool enabled;
  bool offline;
  bool shouldFailSignIn;
  bool shouldFailDelete;
  final Set<AuthIdentityProvider> alreadyLinkedProviders;
  final Map<AuthIdentityProvider, String> existingProviderUserIds;

  int anonymousSignInCalls = 0;
  int deleteAccountCalls = 0;
  final List<AuthIdentityProvider> linkCalls = <AuthIdentityProvider>[];
  final List<AuthIdentityProvider> signInCalls = <AuthIdentityProvider>[];
  int _nextAnonId = 1;

  @override
  AuthSessionInfo? get currentSession => _session;

  @override
  Stream<AuthSessionInfo?> get onSessionChanged => _controller.stream;

  void _setSession(AuthSessionInfo? next) {
    _session = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  @override
  Future<AuthSessionInfo?> ensureAnonymousSession() async {
    if (!enabled) return _session;
    if (_session != null) return _session;
    anonymousSignInCalls++;
    if (offline || shouldFailSignIn) return null;

    final next = AuthSessionInfo(
      userId: 'anon-user-${_nextAnonId++}',
      isAnonymous: true,
    );
    _setSession(next);
    return next;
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
    if (_session == null) {
      return LinkIdentityResult(
        status: LinkIdentityStatus.failed,
        provider: provider,
        message: 'No active session.',
      );
    }
    if (alreadyLinkedProviders.contains(provider)) {
      return LinkIdentityResult(
        status: LinkIdentityStatus.alreadyLinkedToAnotherUser,
        provider: provider,
        message: 'This identity is already linked to another account.',
      );
    }

    final updated = AuthSessionInfo(
      userId: _session!.userId,
      isAnonymous: false,
      linkedProviders: <AuthIdentityProvider>{
        ..._session!.linkedProviders,
        provider,
      },
      email: '${provider.name}@example.com',
    );
    _setSession(updated);
    return LinkIdentityResult(
      status: LinkIdentityStatus.linked,
      provider: provider,
    );
  }

  @override
  Future<AuthSessionInfo?> signInWithProvider(
    AuthIdentityProvider provider,
  ) async {
    signInCalls.add(provider);
    if (!enabled || offline || shouldFailSignIn) return null;
    final userId =
        existingProviderUserIds[provider] ?? 'linked-${provider.name}';
    final next = AuthSessionInfo(
      userId: userId,
      isAnonymous: false,
      linkedProviders: <AuthIdentityProvider>{provider},
      email: '${provider.name}@example.com',
    );
    _setSession(next);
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
    if (shouldFailDelete || _session == null) {
      return const DeleteAccountResult(
        deleted: false,
        message: 'Account deletion failed.',
      );
    }
    _setSession(null);
    return const DeleteAccountResult(deleted: true);
  }

  @override
  Future<void> signOut() async {
    _setSession(null);
  }

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}
