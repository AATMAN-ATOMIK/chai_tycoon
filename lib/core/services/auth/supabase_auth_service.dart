import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../constants/supabase_config.dart';
import 'auth_service.dart';

/// Supabase-backed [AuthService] supporting anonymous sessions, OAuth identity
/// linking (Google / Apple), and server-side account deletion.
final class SupabaseAuthService implements AuthService {
  SupabaseAuthService(this._client) {
    _authSubscription = _client.auth.onAuthStateChange.listen((data) {
      if (!_controller.isClosed) {
        _controller.add(_mapUser(data.session?.user));
      }
    });
  }

  final SupabaseClient _client;
  final StreamController<AuthSessionInfo?> _controller =
      StreamController<AuthSessionInfo?>.broadcast();
  StreamSubscription<AuthState>? _authSubscription;

  @override
  AuthSessionInfo? get currentSession => _mapUser(_client.auth.currentUser);

  @override
  Stream<AuthSessionInfo?> get onSessionChanged => _controller.stream;

  @override
  Future<AuthSessionInfo?> ensureAnonymousSession() async {
    final existing = currentSession;
    if (existing != null) return existing;

    try {
      final response = await _client.auth.signInAnonymously().timeout(
        SupabaseConfig.requestTimeout,
      );
      return _mapUser(response.user ?? _client.auth.currentUser);
    } on TimeoutException catch (e) {
      developer.log(
        'Anonymous sign-in timed out; continuing offline.',
        name: 'SupabaseAuthService',
        error: e,
      );
      return null;
    } on AuthException catch (e) {
      developer.log(
        'Anonymous sign-in failed (${e.statusCode}): ${e.message}',
        name: 'SupabaseAuthService',
        error: e,
      );
      return null;
    } on SocketException catch (e) {
      developer.log(
        'Anonymous sign-in offline; continuing locally.',
        name: 'SupabaseAuthService',
        error: e,
      );
      return null;
    } catch (e, st) {
      developer.log(
        'Unexpected error during anonymous sign-in.',
        name: 'SupabaseAuthService',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  @override
  Future<LinkIdentityResult> linkIdentity(AuthIdentityProvider provider) async {
    if (_client.auth.currentSession == null) {
      return LinkIdentityResult(
        status: LinkIdentityStatus.failed,
        provider: provider,
        message: 'Sign in required before linking an account.',
      );
    }

    try {
      final launched = await _client.auth
          .linkIdentity(
            _toOAuthProvider(provider),
            redirectTo: SupabaseConfig.oauthRedirectUrl,
          )
          .timeout(SupabaseConfig.requestTimeout);
      if (!launched) {
        return LinkIdentityResult(
          status: LinkIdentityStatus.failed,
          provider: provider,
          message: 'Could not launch sign-in flow.',
        );
      }
      return LinkIdentityResult(
        status: LinkIdentityStatus.pendingOAuth,
        provider: provider,
      );
    } on AuthException catch (e) {
      if (_isAlreadyLinkedError(e)) {
        return LinkIdentityResult(
          status: LinkIdentityStatus.alreadyLinkedToAnotherUser,
          provider: provider,
          message:
              'This ${provider.name} account is already linked to another save.',
        );
      }
      return LinkIdentityResult(
        status: LinkIdentityStatus.failed,
        provider: provider,
        message: e.message,
      );
    } on TimeoutException {
      return LinkIdentityResult(
        status: LinkIdentityStatus.offline,
        provider: provider,
        message: 'Connection timed out while linking account.',
      );
    } on SocketException {
      return LinkIdentityResult(
        status: LinkIdentityStatus.offline,
        provider: provider,
        message: 'No internet connection.',
      );
    } catch (e, st) {
      developer.log(
        'Failed to link identity ${provider.name}.',
        name: 'SupabaseAuthService',
        error: e,
        stackTrace: st,
      );
      return LinkIdentityResult(
        status: LinkIdentityStatus.failed,
        provider: provider,
        message: 'Unable to link account right now.',
      );
    }
  }

  @override
  Future<AuthSessionInfo?> signInWithProvider(
    AuthIdentityProvider provider,
  ) async {
    try {
      await _client.auth
          .signInWithOAuth(
            _toOAuthProvider(provider),
            redirectTo: SupabaseConfig.oauthRedirectUrl,
          )
          .timeout(SupabaseConfig.requestTimeout);
      return currentSession;
    } catch (e, st) {
      developer.log(
        'Failed to sign in with ${provider.name}.',
        name: 'SupabaseAuthService',
        error: e,
        stackTrace: st,
      );
      return null;
    }
  }

  @override
  Future<DeleteAccountResult> deleteAccount() async {
    if (_client.auth.currentSession == null) {
      return const DeleteAccountResult(
        deleted: false,
        message: 'No active cloud account to delete.',
      );
    }

    try {
      final response = await _client.functions
          .invoke('delete-account', method: HttpMethod.post)
          .timeout(SupabaseConfig.requestTimeout);
      if (response.status < 200 || response.status >= 300) {
        return DeleteAccountResult(
          deleted: false,
          message: 'Server returned status ${response.status}.',
        );
      }
      await signOut();
      return const DeleteAccountResult(deleted: true);
    } on FunctionException catch (e) {
      developer.log(
        'delete-account function failed (${e.status})',
        name: 'SupabaseAuthService',
        error: e,
      );
      return DeleteAccountResult(
        deleted: false,
        message: 'Account deletion failed (${e.status}).',
      );
    } on TimeoutException {
      return const DeleteAccountResult(
        deleted: false,
        message: 'Request timed out. Please try again when online.',
      );
    } on SocketException {
      return const DeleteAccountResult(
        deleted: false,
        message: 'No internet connection.',
      );
    } catch (e, st) {
      developer.log(
        'Unexpected error deleting account.',
        name: 'SupabaseAuthService',
        error: e,
        stackTrace: st,
      );
      return const DeleteAccountResult(
        deleted: false,
        message: 'Unable to delete account right now.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut().timeout(SupabaseConfig.requestTimeout);
    } catch (e, st) {
      developer.log(
        'Sign-out error ignored.',
        name: 'SupabaseAuthService',
        error: e,
        stackTrace: st,
      );
    }
  }

  @override
  void dispose() {
    unawaited(_authSubscription?.cancel());
    unawaited(_controller.close());
  }

  static OAuthProvider _toOAuthProvider(AuthIdentityProvider provider) {
    return switch (provider) {
      AuthIdentityProvider.google => OAuthProvider.google,
      AuthIdentityProvider.apple => OAuthProvider.apple,
    };
  }

  static bool _isAlreadyLinkedError(AuthException error) {
    final code = error.code?.toLowerCase() ?? '';
    if (code == 'identity_already_exists' ||
        code == 'user_already_exists' ||
        code == 'email_exists') {
      return true;
    }
    final msg = error.message.toLowerCase();
    return msg.contains('already linked') ||
        msg.contains('already associated') ||
        msg.contains('identity is already');
  }

  static AuthSessionInfo? _mapUser(User? user) {
    if (user == null) return null;
    final linked = <AuthIdentityProvider>{};
    final identities = user.identities;
    if (identities != null) {
      for (final identity in identities) {
        switch (identity.provider.toLowerCase()) {
          case 'google':
            linked.add(AuthIdentityProvider.google);
          case 'apple':
            linked.add(AuthIdentityProvider.apple);
        }
      }
    }
    return AuthSessionInfo(
      userId: user.id,
      isAnonymous: user.isAnonymous,
      linkedProviders: linked,
      email: user.email,
    );
  }
}
