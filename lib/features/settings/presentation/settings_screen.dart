import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/service_providers.dart';
import '../../../core/services/auth/auth_repository.dart';
import '../../../core/services/auth/fake_auth_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/chai_icon_tile.dart';
import '../../../core/widgets/chai_level_badge.dart';
import '../../../core/widgets/chai_preview.dart';
import '../../cloud_save/data/cloud_sync_service.dart';
import '../../cloud_save/presentation/cloud_save_providers.dart';
import '../../game/presentation/game_controller.dart';
import '../domain/settings_state.dart';
import 'settings_controller.dart';

const Color _modalBorder = Color(0xFFC99B63);
const Color _modalLedge = Color(0xFFB8864D);
const Color _closeLedge = Color(0xFFD7B98E);
const Color _rowDivider = Color(0xFFEFE0C6);
const Color _discordBlue = Color(0xFF5865F2);
const Color _discordBorder = Color(0xFF4752C4);
const Color _discordLedge = Color(0xFF3A44A3);
const Color _discordTintBg = Color(0xFFEEF0FF);
const Color _discordTintBorder = Color(0xFF9AA3F5);
const Color _discordTintLedge = Color(0xFFC7CCFA);
const Color _discordTintText = Color(0xFF3B44A8);
const Color _toggleOnBorder = Color(0xFF2E7D32);
const Color _toggleOnInner = Color(0xFF388E3C);
const Color _toggleOffBorder = Color(0xFFC9A673);
const Color _toggleOffKnobBorder = Color(0xFFA88454);

/// Opens the Settings overlay with a blurred warm scrim matching Paper's
/// `Chai Empire · Settings` modal.
Future<void> showSettingsDialog(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss Settings dialog',
    barrierColor: const Color(0x8F361C0C),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) {
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
        child: const SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: Material(
                type: MaterialType.transparency,
                child: SettingsDialog(),
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// Redesigned Settings modal matching Paper's `Chai Empire · Settings` and
/// `Chai Empire · Settings (Signed in)` artboards.
class SettingsDialog extends ConsumerStatefulWidget {
  const SettingsDialog({super.key});

  @override
  ConsumerState<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends ConsumerState<SettingsDialog> {
  bool _busy = false;
  String? _feedback;

  Future<void> _signIn(AuthIdentityProvider provider) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _feedback = null;
    });
    final auth = ref.read(authRepositoryProvider);
    final result = provider == AuthIdentityProvider.google
        ? await auth.signInWithGoogle()
        : await auth.signInWithDiscord();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _feedback = switch (result.status) {
        SignInStatus.signedIn => 'Signed in.',
        SignInStatus.pendingOAuth =>
          'Complete ${_providerLabel(provider)} sign-in in the browser.',
        SignInStatus.offline => 'Offline. Try signing in when connected.',
        SignInStatus.failed => result.message ?? 'Could not sign in right now.',
      };
    });
  }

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
          backgroundColor: AppColors.cream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: _modalBorder, width: 1.8),
          ),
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
          backgroundColor: AppColors.cream,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: _modalBorder, width: 1.8),
          ),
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

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final settings = ref.watch(settingsControllerProvider);
    final settingsNotifier = ref.read(settingsControllerProvider.notifier);
    final configured = ref.watch(supabaseConfiguredProvider);
    final user = ref.watch(authUserProvider).value;
    final syncStatus = ref.watch(cloudSyncStatusProvider);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 360),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: _modalBorder, width: 2.2),
          boxShadow: const [
            BoxShadow(color: _modalLedge, offset: Offset(0, 6), blurRadius: 0),
            BoxShadow(
              color: Color(0x52261206),
              offset: Offset(0, 16),
              blurRadius: 32,
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SETTINGS',
                        style: textTheme.headlineMedium?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: AppColors.deepBrown,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Audio, reminders & cloud backup',
                        style: textTheme.bodyMedium?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.chaiBrown,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _TactileCloseButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const _SectionLabel(text: 'PREFERENCES'),
            const SizedBox(height: 7),
            _PreferencesCard(
              settings: settings,
              onSoundChanged: settingsNotifier.setSoundEnabled,
              onHapticsChanged: settingsNotifier.setHapticsEnabled,
              onNotificationsChanged: settingsNotifier.setNotificationsEnabled,
            ),
            const SizedBox(height: 16),
            const _SectionLabel(text: 'CLOUD SAVE & ACCOUNT'),
            const SizedBox(height: 7),
            _CloudAccountCard(
              configured: configured,
              user: user,
              syncStatus: syncStatus,
              busy: _busy,
              feedback: _feedback,
              onSignIn: _signIn,
              onLinkProvider: _linkProvider,
              onSignOut: _signOut,
              onDeleteAccount: _deleteAccount,
            ),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Text(
                    'Saved locally on device',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.chaiBrown,
                    ),
                  ),
                  Text(
                    'Chai Empire · v1.0.0',
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF835A3C),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
          color: AppColors.chaiBrown,
        ),
      ),
    );
  }
}

class _TactileCloseButton extends StatelessWidget {
  const _TactileCloseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Close',
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.tan,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: _modalBorder, width: 1.5),
            boxShadow: const [
              BoxShadow(
                color: _closeLedge,
                offset: Offset(0, 2.5),
                blurRadius: 0,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.close_rounded,
            size: 18,
            color: AppColors.deepBrown,
          ),
        ),
      ),
    );
  }
}

class _PreferencesCard extends StatelessWidget {
  const _PreferencesCard({
    required this.settings,
    required this.onSoundChanged,
    required this.onHapticsChanged,
    required this.onNotificationsChanged,
  });

  final SettingsState settings;
  final ValueChanged<bool> onSoundChanged;
  final ValueChanged<bool> onHapticsChanged;
  final ValueChanged<bool> onNotificationsChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.ivoryCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.warmBorder, width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            offset: Offset(0, 3),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PreferenceToggleRow(
            icon: Icons.volume_up_rounded,
            iconBg: AppColors.peachTile,
            iconBorder: AppColors.floatingRewardBorder,
            iconColor: AppColors.deepBrown,
            title: 'Sound Effects',
            subtitle: 'Brewing, taps & coin chimes',
            value: settings.soundEnabled,
            showDivider: true,
            onChanged: onSoundChanged,
          ),
          _PreferenceToggleRow(
            icon: Icons.vibration_rounded,
            iconBg: AppColors.purpleLight,
            iconBorder: AppColors.purpleLightBorder,
            iconColor: AppColors.purpleText,
            title: 'Haptics',
            subtitle: 'Tactile vibration on every tap',
            value: settings.hapticsEnabled,
            showDivider: true,
            onChanged: onHapticsChanged,
          ),
          _PreferenceToggleRow(
            icon: Icons.notifications_rounded,
            iconBg: AppColors.peachTile,
            iconBorder: AppColors.floatingRewardBorder,
            iconColor: AppColors.deepBrown,
            title: 'Offline Reminders',
            subtitle: 'Alert when your stalls are full',
            value: settings.notificationsEnabled,
            showDivider: false,
            onChanged: onNotificationsChanged,
          ),
        ],
      ),
    );
  }
}

class _PreferenceToggleRow extends StatelessWidget {
  const _PreferenceToggleRow({
    required this.icon,
    required this.iconBg,
    required this.iconBorder,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.showDivider,
    required this.onChanged,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconBorder;
  final Color iconColor;
  final String title;
  final String subtitle;
  final bool value;
  final bool showDivider;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      toggled: value,
      label: title,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.vertical(
          top: showDivider ? const Radius.circular(18) : Radius.zero,
          bottom: showDivider ? Radius.zero : const Radius.circular(18),
        ),
        child: Container(
          decoration: BoxDecoration(
            border: showDivider
                ? const Border(bottom: BorderSide(color: _rowDivider, width: 1))
                : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(color: iconBorder, width: 1.3),
                ),
                child: ChaiIconTile(
                  size: 38,
                  borderRadius: 10,
                  backgroundColor: iconBg,
                  child: Icon(icon, size: 20, color: iconColor),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepBrown,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.chaiBrown,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _ChaiToggleSwitch(value: value, onChanged: onChanged),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChaiToggleSwitch extends StatelessWidget {
  const _ChaiToggleSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        width: 50,
        height: 28,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: value ? AppColors.green : AppColors.comboEmpty,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: value ? _toggleOnBorder : _toggleOffBorder,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: value ? _toggleOnInner : const Color(0xFFD6B889),
              offset: const Offset(0, 1.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: const Color(0xFFFFFDF7),
              shape: BoxShape.circle,
              border: Border.all(
                color: value ? _toggleOnBorder : _toggleOffKnobBorder,
                width: 1.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CloudAccountCard extends StatelessWidget {
  const _CloudAccountCard({
    required this.configured,
    required this.user,
    required this.syncStatus,
    required this.busy,
    required this.feedback,
    required this.onSignIn,
    required this.onLinkProvider,
    required this.onSignOut,
    required this.onDeleteAccount,
  });

  final bool configured;
  final AuthUser? user;
  final CloudSyncStatusSnapshot syncStatus;
  final bool busy;
  final String? feedback;
  final ValueChanged<AuthIdentityProvider> onSignIn;
  final ValueChanged<AuthIdentityProvider> onLinkProvider;
  final VoidCallback onSignOut;
  final VoidCallback onDeleteAccount;

  @override
  Widget build(BuildContext context) {
    final content = user != null && configured
        ? _SignedInSection(
            user: user!,
            syncStatus: syncStatus,
            busy: busy,
            onLinkProvider: onLinkProvider,
            onSignOut: onSignOut,
            onDeleteAccount: onDeleteAccount,
          )
        : _SignedOutSection(
            configured: configured,
            busy: busy,
            onSignIn: onSignIn,
          );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.ivoryCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.warmBorder, width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: AppColors.cardShadow,
            offset: Offset(0, 3),
            blurRadius: 6,
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(13, 13, 13, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          content,
          if (feedback != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.warmTile,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.softBorder, width: 1),
              ),
              child: Text(
                feedback!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.deepBrown,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SignedOutSection extends StatelessWidget {
  const _SignedOutSection({
    required this.configured,
    required this.busy,
    required this.onSignIn,
  });

  final bool configured;
  final bool busy;
  final ValueChanged<AuthIdentityProvider> onSignIn;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: AppColors.softBorder, width: 1.3),
              ),
              child: const ChaiIconTile(
                size: 38,
                borderRadius: 10,
                backgroundColor: AppColors.tan,
                child: Icon(
                  Icons.cloud_upload_rounded,
                  size: 20,
                  color: AppColors.deepBrown,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        configured
                            ? 'Back up your empire'
                            : 'Local save active',
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepBrown,
                          height: 1.15,
                        ),
                      ),
                      const ChaiLevelBadge(
                        label: 'LOCAL ONLY',
                        backgroundColor: Color(0xFFFFE8A3),
                        borderColor: AppColors.coinShadow,
                        textColor: Color(0xFF6A3D12),
                        fontSize: 8.5,
                        letterSpacing: 0.5,
                        borderRadius: 999,
                        padding: EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    configured
                        ? 'Sign in to sync across devices and join the leaderboard.'
                        : 'Cloud backup is not configured in this build.',
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.chaiBrown,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (configured) ...[
          const SizedBox(height: 14),
          _SocialSignInButton(
            label: 'Continue with Google',
            backgroundColor: AppColors.white,
            borderColor: const Color(0xFFD5BFA0),
            ledgeColor: const Color(0xFFC7AC87),
            textColor: AppColors.deepBrown,
            leading: const _GoogleLogo(size: 18),
            onPressed: busy
                ? null
                : () => onSignIn(AuthIdentityProvider.google),
          ),
          const SizedBox(height: 10),
          _SocialSignInButton(
            label: 'Continue with Discord',
            backgroundColor: _discordBlue,
            borderColor: _discordBorder,
            ledgeColor: _discordLedge,
            textColor: AppColors.white,
            leading: const _DiscordLogo(size: 20, color: AppColors.white),
            onPressed: busy
                ? null
                : () => onSignIn(AuthIdentityProvider.discord),
          ),
        ],
      ],
    );
  }
}

class _SignedInSection extends StatelessWidget {
  const _SignedInSection({
    required this.user,
    required this.syncStatus,
    required this.busy,
    required this.onLinkProvider,
    required this.onSignOut,
    required this.onDeleteAccount,
  });

  final AuthUser user;
  final CloudSyncStatusSnapshot syncStatus;
  final bool busy;
  final ValueChanged<AuthIdentityProvider> onLinkProvider;
  final VoidCallback onSignOut;
  final VoidCallback onDeleteAccount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final badge = _syncBadge(syncStatus.state);
    final email = user.email ?? 'Chai Empire Account';
    final initial = email.isNotEmpty ? email[0].toUpperCase() : 'C';
    final googleLinked = user.isLinked(AuthIdentityProvider.google);
    final discordLinked = user.isLinked(AuthIdentityProvider.discord);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.coinGold,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.coinStroke, width: 1.6),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.coinShadow,
                    offset: Offset(0, 2),
                    blurRadius: 0,
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepBrown,
                ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepBrown,
                        ),
                      ),
                      ChaiLevelBadge(
                        label: badge.label,
                        backgroundColor: badge.bg,
                        borderColor: badge.border,
                        textColor: badge.text,
                        fontSize: 8.5,
                        letterSpacing: 0.5,
                        borderRadius: 999,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    badge.subtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: AppColors.chaiBrown,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, thickness: 1, color: _rowDivider),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: googleLinked
                  ? const _LinkedProviderChip(
                      label: 'Google · Linked',
                      leading: _GoogleLogo(size: 14),
                    )
                  : _LinkProviderButton(
                      label: 'Link Google',
                      backgroundColor: AppColors.white,
                      borderColor: const Color(0xFFD5BFA0),
                      ledgeColor: const Color(0xFFC7AC87),
                      textColor: AppColors.deepBrown,
                      leading: const _GoogleLogo(size: 14),
                      onPressed: busy
                          ? null
                          : () => onLinkProvider(AuthIdentityProvider.google),
                    ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: discordLinked
                  ? const _LinkedProviderChip(
                      label: 'Discord · Linked',
                      leading: _DiscordLogo(size: 16, color: _discordBlue),
                    )
                  : _LinkProviderButton(
                      label: 'Link Discord',
                      backgroundColor: _discordTintBg,
                      borderColor: _discordTintBorder,
                      ledgeColor: _discordTintLedge,
                      textColor: _discordTintText,
                      leading: const _DiscordLogo(
                        size: 16,
                        color: _discordBlue,
                      ),
                      onPressed: busy
                          ? null
                          : () => onLinkProvider(AuthIdentityProvider.discord),
                    ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, thickness: 1, color: _rowDivider),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 6,
          children: [
            _SignOutButton(onPressed: busy ? null : onSignOut),
            TextButton.icon(
              onPressed: busy ? null : onDeleteAccount,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.error,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 16),
              label: const Text(
                'Delete Account',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ],
    );
  }

  _SyncBadgeStyle _syncBadge(CloudSyncState state) {
    return switch (state) {
      CloudSyncState.synced => const _SyncBadgeStyle(
        label: 'SYNCED',
        subtitle: 'Cloud save up to date',
        bg: AppColors.softGreenBg,
        border: AppColors.softGreenBorder,
        text: AppColors.positiveGreen,
      ),
      CloudSyncState.syncing => const _SyncBadgeStyle(
        label: 'SYNCING',
        subtitle: 'Backing up your progress...',
        bg: AppColors.purpleLight,
        border: AppColors.purpleLightBorder,
        text: AppColors.purpleText,
      ),
      CloudSyncState.offline => const _SyncBadgeStyle(
        label: 'OFFLINE',
        subtitle: 'Changes queued until back online',
        bg: Color(0xFFFFE8A3),
        border: AppColors.coinShadow,
        text: Color(0xFF6A3D12),
      ),
      CloudSyncState.conflict => const _SyncBadgeStyle(
        label: 'CONFLICT',
        subtitle: 'Save conflict needs your choice',
        bg: Color(0xFFFFE8A3),
        border: AppColors.coinShadow,
        text: Color(0xFF6A3D12),
      ),
      CloudSyncState.error => const _SyncBadgeStyle(
        label: 'RETRYING',
        subtitle: 'Sync failed · will retry shortly',
        bg: Color(0xFFFDECEA),
        border: Color(0xFFEF9A9A),
        text: AppColors.error,
      ),
      CloudSyncState.idle => const _SyncBadgeStyle(
        label: 'READY',
        subtitle: 'Cloud sync ready',
        bg: AppColors.softGreenBg,
        border: AppColors.softGreenBorder,
        text: AppColors.positiveGreen,
      ),
      CloudSyncState.notConfigured ||
      CloudSyncState.signedOut => const _SyncBadgeStyle(
        label: 'LOCAL ONLY',
        subtitle: 'Local only · sign in to back up',
        bg: Color(0xFFFFE8A3),
        border: AppColors.coinShadow,
        text: Color(0xFF6A3D12),
      ),
    };
  }
}

final class _SyncBadgeStyle {
  const _SyncBadgeStyle({
    required this.label,
    required this.subtitle,
    required this.bg,
    required this.border,
    required this.text,
  });

  final String label;
  final String subtitle;
  final Color bg;
  final Color border;
  final Color text;
}

class _SocialSignInButton extends StatefulWidget {
  const _SocialSignInButton({
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.ledgeColor,
    required this.textColor,
    required this.leading,
    required this.onPressed,
  });

  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final Color ledgeColor;
  final Color textColor;
  final Widget leading;
  final VoidCallback? onPressed;

  @override
  State<_SocialSignInButton> createState() => _SocialSignInButtonState();
}

class _SocialSignInButtonState extends State<_SocialSignInButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final depth = _pressed && enabled ? 1.0 : 3.0;
    final topOffset = _pressed && enabled ? 2.0 : 0.0;

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.65,
        child: SizedBox(
          height: 46,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 70),
            margin: EdgeInsets.only(top: topOffset, bottom: 3.0 - topOffset),
            decoration: BoxDecoration(
              color: widget.backgroundColor,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: widget.borderColor, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: widget.ledgeColor,
                  offset: Offset(0, depth),
                  blurRadius: 0,
                ),
              ],
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                widget.leading,
                const SizedBox(width: 9),
                Flexible(
                  child: Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: widget.textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkedProviderChip extends StatelessWidget {
  const _LinkedProviderChip({required this.label, required this.leading});

  final String label;
  final Widget leading;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: const Color(0xFFF3FAF3),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.softGreenBorder, width: 1.3),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      alignment: Alignment.center,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          leading,
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AppColors.positiveGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkProviderButton extends StatelessWidget {
  const _LinkProviderButton({
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.ledgeColor,
    required this.textColor,
    required this.leading,
    required this.onPressed,
  });

  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final Color ledgeColor;
  final Color textColor;
  final Widget leading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Opacity(
        opacity: onPressed != null ? 1 : 0.65,
        child: Container(
          height: 38,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: borderColor, width: 1.3),
            boxShadow: [
              BoxShadow(
                color: ledgeColor,
                offset: const Offset(0, 2),
                blurRadius: 0,
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              leading,
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Opacity(
        opacity: onPressed != null ? 1 : 0.65,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.tan,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: _modalBorder, width: 1.4),
            boxShadow: const [
              BoxShadow(
                color: _closeLedge,
                offset: Offset(0, 2.5),
                blurRadius: 0,
              ),
            ],
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.logout_rounded, size: 15, color: AppColors.deepBrown),
              SizedBox(width: 6),
              Text(
                'Sign Out',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepBrown,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoogleLogo extends StatelessWidget {
  const _GoogleLogo({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _GoogleLogoPainter());
  }
}

final class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2 * s
      ..strokeCap = StrokeCap.butt;
    final rect = Rect.fromLTWH(3 * s, 3 * s, 18 * s, 18 * s);

    stroke.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.35, 1.55, false, stroke);

    stroke.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.35, 1.58, false, stroke);

    stroke.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.72, 1.63, false, stroke);

    stroke.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.1, 0.85, false, stroke);

    final bar = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    canvas.drawRect(Rect.fromLTWH(12 * s, 10 * s, 10.6 * s, 4.1 * s), bar);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _DiscordLogo extends StatelessWidget {
  const _DiscordLogo({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 0.76),
      painter: _DiscordLogoPainter(color),
    );
  }
}

final class _DiscordLogoPainter extends CustomPainter {
  const _DiscordLogoPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 24;
    final sy = size.height / 18;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final body = Path()
      ..moveTo(4.2 * sx, 2.4 * sy)
      ..quadraticBezierTo(7.4 * sx, 0.8 * sy, 9.6 * sx, 1.2 * sy)
      ..lineTo(10.2 * sx, 2.6 * sy)
      ..quadraticBezierTo(12 * sx, 2.3 * sy, 13.8 * sx, 2.6 * sy)
      ..lineTo(14.4 * sx, 1.2 * sy)
      ..quadraticBezierTo(16.6 * sx, 0.8 * sy, 19.8 * sx, 2.4 * sy)
      ..cubicTo(22.2 * sx, 6.4 * sy, 23.2 * sx, 10.6 * sy, 22.4 * sx, 14.8 * sy)
      ..quadraticBezierTo(19.6 * sx, 17 * sy, 16.4 * sx, 17.4 * sy)
      ..lineTo(15.2 * sx, 15.2 * sy)
      ..quadraticBezierTo(12 * sx, 16.1 * sy, 8.8 * sx, 15.2 * sy)
      ..lineTo(7.6 * sx, 17.4 * sy)
      ..quadraticBezierTo(4.4 * sx, 17 * sy, 1.6 * sx, 14.8 * sy)
      ..cubicTo(0.8 * sx, 10.6 * sy, 1.8 * sx, 6.4 * sy, 4.2 * sx, 2.4 * sy)
      ..close();

    final eyeLeft = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(8.4 * sx, 10.2 * sy),
          width: 3.4 * sx,
          height: 4.1 * sy,
        ),
      );
    final eyeRight = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(15.6 * sx, 10.2 * sy),
          width: 3.4 * sx,
          height: 4.1 * sy,
        ),
      );

    final withEyes = Path.combine(
      PathOperation.difference,
      Path.combine(PathOperation.difference, body, eyeLeft),
      eyeRight,
    );
    canvas.drawPath(withEyes, fill);
  }

  @override
  bool shouldRepaint(covariant _DiscordLogoPainter oldDelegate) =>
      oldDelegate.color != color;
}

@ChaiPreview(
  name: 'Settings Modal · Signed Out',
  group: 'Screens',
  size: Size(390, 700),
)
Widget settingsDialogSignedOutPreview() => ProviderScope(
  overrides: [
    supabaseConfiguredProvider.overrideWithValue(true),
    authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
    initialSettingsProvider.overrideWithValue(
      const SettingsState(
        soundEnabled: true,
        hapticsEnabled: true,
        notificationsEnabled: false,
      ),
    ),
  ],
  child: const Center(child: SettingsDialog()),
);
