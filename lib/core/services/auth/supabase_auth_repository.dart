import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart' hide AuthUser;

import '../../constants/supabase_config.dart';
import 'auth_repository.dart';

/// Supabase-backed [AuthRepository] supporting Google and Discord OAuth,
/// manual identity linking, and server-side account deletion.
final class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client) {
    _authSubscription = _client.auth.onAuthStateChange.listen((data) {
      if (!_controller.isClosed) {
        _controller.add(_mapUser(data.session?.user));
      }
    });
  }

  final SupabaseClient _client;
  final StreamController<AuthUser?> _controller =
      StreamController<AuthUser?>.broadcast();
  StreamSubscription<AuthState>? _authSubscription;

  @override
  AuthUser? get currentUser => _mapUser(_client.auth.currentUser);

  @override
  Stream<AuthUser?> get currentUserStream => _controller.stream;

  @override
  Future<SignInResult> signInWithGoogle() =>
      _signInWithOAuth(AuthIdentityProvider.google);

  @override
  Future<SignInResult> signInWithDiscord() =>
      _signInWithOAuth(AuthIdentityProvider.discord);

  Future<SignInResult> _signInWithOAuth(AuthIdentityProvider provider) async {
    try {
      final launched = await _client.auth
          .signInWithOAuth(
            _toOAuthProvider(provider),
            redirectTo: SupabaseConfig.oauthRedirectUrl,
          )
          .timeout(SupabaseConfig.requestTimeout);
      if (!launched) {
        return SignInResult(
          status: SignInStatus.failed,
          provider: provider,
          message: 'Could not open sign-in flow.',
        );
      }
      final user = currentUser;
      return SignInResult(
        status: user != null
            ? SignInStatus.signedIn
            : SignInStatus.pendingOAuth,
        provider: provider,
        user: user,
      );
    } on TimeoutException {
      return SignInResult(
        status: SignInStatus.offline,
        provider: provider,
        message: 'Connection timed out while signing in.',
      );
    } on SocketException {
      return SignInResult(
        status: SignInStatus.offline,
        provider: provider,
        message: 'No internet connection.',
      );
    } on AuthException catch (e) {
      developer.log(
        'OAuth sign-in failed (${e.statusCode}): ${e.message}',
        name: 'SupabaseAuthRepository',
        error: e,
      );
      return SignInResult(
        status: SignInStatus.failed,
        provider: provider,
        message: e.message,
      );
    } catch (e, st) {
      developer.log(
        'Unexpected error signing in with ${provider.name}.',
        name: 'SupabaseAuthRepository',
        error: e,
        stackTrace: st,
      );
      return SignInResult(
        status: SignInStatus.failed,
        provider: provider,
        message: 'Unable to sign in right now.',
      );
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
        name: 'SupabaseAuthRepository',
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
  Future<AuthUser?> switchAccount(AuthIdentityProvider provider) async {
    final result = await _signInWithOAuth(provider);
    return result.user ?? currentUser;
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
        name: 'SupabaseAuthRepository',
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
        name: 'SupabaseAuthRepository',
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
        name: 'SupabaseAuthRepository',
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
      AuthIdentityProvider.discord => OAuthProvider.discord,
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

  static AuthUser? _mapUser(User? user) {
    // Reject anonymous users at the client repository boundary too.
    if (user == null || user.isAnonymous) return null;
    final linked = <AuthIdentityProvider>{};
    final identities = user.identities;
    if (identities != null) {
      for (final identity in identities) {
        switch (identity.provider.toLowerCase()) {
          case 'google':
            linked.add(AuthIdentityProvider.google);
          case 'discord':
            linked.add(AuthIdentityProvider.discord);
        }
      }
    }
    return AuthUser(
      userId: user.id,
      linkedProviders: linked,
      email: user.email,
    );
  }
}
