import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/service_providers.dart';
import '../../../core/services/auth/auth_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../cloud_save/data/cloud_sync_service.dart';
import '../../cloud_save/presentation/cloud_save_providers.dart';
import '../../game/presentation/game_controller.dart';
import '../../leaderboard/presentation/leaderboard_sign_in_prompt.dart';

/// Opens the Settings overlay via [showDialog].
Future<void> showSettingsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => const _SettingsDialog(),
  );
}

class _SettingsDialog extends ConsumerStatefulWidget {
  const _SettingsDialog();

  @override
  ConsumerState<_SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends ConsumerState<_SettingsDialog> {
  bool _busy = false;
  String? _feedback;

  Future<void> _linkProvider(AuthIdentityProvider provider) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    final auth = ref.read(authRepositoryProvider);
    final result = await auth.linkIdentity(provider);
    if (!mounted) return;
    setState(() => _busy = false);

    switch (result.status) {
      case LinkIdentityStatus.linked:
        setState(() {
          _feedback = 'Linked ${_providerLabel(provider)} account.';
        });
      case LinkIdentityStatus.pendingOAuth:
        setState(() {
          _feedback =
              'Complete ${_providerLabel(provider)} sign-in in the browser.';
        });
      case LinkIdentityStatus.alreadyLinkedToAnotherUser:
        final switchAccount = await _confirmSwitchToExistingAccount(provider);
        if (switchAccount == true && mounted) {
          setState(() => _busy = true);
          final user = await auth.switchAccount(provider);
          if (user != null && mounted) {
            await ref
                .read(gameControllerProvider.notifier)
                .pullCloudSave(forceReplaceLocal: true);
          }
          if (mounted) {
            setState(() {
              _busy = false;
              _feedback = user != null
                  ? 'Switched to existing ${_providerLabel(provider)} account.'
                  : 'Could not switch accounts right now.';
            });
          }
        }
      case LinkIdentityStatus.offline:
        setState(() => _feedback = 'Offline. Try linking when connected.');
      case LinkIdentityStatus.failed:
        setState(
          () =>
              _feedback = result.message ?? 'Could not link account right now.',
        );
    }
  }

  Future<bool?> _confirmSwitchToExistingAccount(AuthIdentityProvider provider) {
    final label = _providerLabel(provider);
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Account Already Linked'),
          content: Text(
            'This $label account is already linked to another Chai Empire save. '
            'Load that account\'s cloud save instead?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Load Save'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _signOut() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    await ref.read(gameControllerProvider.notifier).handleSignOut();
    if (mounted) {
      setState(() {
        _busy = false;
        _feedback = 'Signed out. Local progress is saved on this device.';
      });
    }
  }

  Future<void> _deleteAccount() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Account?'),
          content: const Text(
            'This permanently deletes your cloud account and synced save data. '
            'Your local save on this device remains playable offline.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppColors.error),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      _busy = true;
      _feedback = null;
    });

    final auth = ref.read(authRepositoryProvider);
    final result = await auth.deleteAccount();
    if (!mounted) return;

    if (result.deleted) {
      await ref.read(cloudSyncServiceProvider).resetMetadata();
      if (mounted) {
        ref
            .read(cloudSyncStatusProvider.notifier)
            .update(ref.read(cloudSyncServiceProvider));
        setState(() {
          _busy = false;
          _feedback = 'Account deleted. Local progress remains on this device.';
        });
      }
    } else {
      setState(() {
        _busy = false;
        _feedback = result.message ?? 'Could not delete account.';
      });
    }
  }

  String _providerLabel(AuthIdentityProvider provider) {
    return switch (provider) {
      AuthIdentityProvider.google => 'Google',
      AuthIdentityProvider.discord => 'Discord',
    };
  }

  String _syncLabel(CloudSyncStatusSnapshot status) {
    return switch (status.state) {
      CloudSyncState.notConfigured => 'Local only (cloud not configured)',
      CloudSyncState.signedOut => 'Local only · sign in to back up',
      CloudSyncState.idle => 'Cloud sync ready',
      CloudSyncState.syncing => 'Syncing...',
      CloudSyncState.synced => 'Cloud save up to date',
      CloudSyncState.offline => 'Offline · changes queued',
      CloudSyncState.conflict => 'Save conflict pending',
      CloudSyncState.error => 'Sync failed · will retry',
    };
  }

  @override
  Widget build(BuildContext context) {
    final configured = ref.watch(supabaseConfiguredProvider);
    final user = ref.watch(authUserProvider).value;
    final syncStatus = ref.watch(cloudSyncStatusProvider);

    return AlertDialog(
      title: const Text('Settings'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sound, haptics, and offline reminder settings will live here.',
            ),
            const SizedBox(height: 16),
            Text(
              'Cloud Save & Account',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              _syncLabel(syncStatus),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: AppColors.chaiBrown),
            ),
            if (configured && user == null) ...[
              const SizedBox(height: 8),
              SignInPromptBanner(
                onSignedIn: () {
                  if (mounted) {
                    setState(() => _feedback = 'Signed in.');
                  }
                },
              ),
            ],
            if (configured && user != null) ...[
              const SizedBox(height: 6),
              Text(
                'Signed in'
                '${user.email != null ? ' (${user.email})' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (!user.isLinked(AuthIdentityProvider.google))
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => _linkProvider(AuthIdentityProvider.google),
                      child: const Text('Link Google'),
                    ),
                  if (!user.isLinked(AuthIdentityProvider.discord))
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => _linkProvider(AuthIdentityProvider.discord),
                      child: const Text('Link Discord'),
                    ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton(
                    onPressed: _busy ? null : _signOut,
                    child: const Text('Sign Out'),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _deleteAccount,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.error,
                    ),
                    child: const Text('Delete Account'),
                  ),
                ],
              ),
            ],
            if (_feedback != null) ...[
              const SizedBox(height: 6),
              Text(
                _feedback!,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.deepBrown),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
