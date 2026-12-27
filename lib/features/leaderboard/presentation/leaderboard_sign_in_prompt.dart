import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers/service_providers.dart';
import '../../../core/services/auth/auth_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../cloud_save/presentation/cloud_save_providers.dart';

/// Non-blocking, dismissible sign-in prompt for settings and leaderboard views.
///
/// Reuses the app's existing palette and button styles; never shown during
/// active tapping.
class SignInPromptBanner extends ConsumerWidget {
  const SignInPromptBanner({
    this.onSignedIn,
    this.showDismiss = true,
    super.key,
  });

  final VoidCallback? onSignedIn;
  final bool showDismiss;

  Future<void> _signIn(
    BuildContext context,
    WidgetRef ref,
    AuthIdentityProvider provider,
  ) async {
    final auth = ref.read(authRepositoryProvider);
    final result = provider == AuthIdentityProvider.google
        ? await auth.signInWithGoogle()
        : await auth.signInWithDiscord();
    if (result.status == SignInStatus.signedIn && onSignedIn != null) {
      onSignedIn!();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dismissed = ref.watch(signInPromptDismissedProvider);
    if (showDismiss && dismissed) return const SizedBox.shrink();

    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warmHighlight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.softBorder, width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Sign in to back up progress and join the leaderboard',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.deepBrown,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (showDismiss)
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 16),
                  color: AppColors.chaiBrown,
                  tooltip: 'Dismiss',
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: () => ref
                      .read(signInPromptDismissedProvider.notifier)
                      .dismiss(),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton(
                onPressed: () =>
                    _signIn(context, ref, AuthIdentityProvider.google),
                child: const Text('Sign in with Google'),
              ),
              TextButton(
                onPressed: () =>
                    _signIn(context, ref, AuthIdentityProvider.discord),
                child: const Text('Sign in with Discord'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
