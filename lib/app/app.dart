import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/providers/service_providers.dart';
import '../core/services/auth/auth_repository.dart';
import '../core/theme/app_theme.dart';
import '../features/cloud_save/presentation/cloud_save_providers.dart';
import '../features/game/presentation/game_controller.dart';
import 'router.dart';

/// Root application widget wiring theme, GoRouter, and lifecycle saves.
class ChaiEmpireApp extends ConsumerStatefulWidget {
  const ChaiEmpireApp({super.key});

  @override
  ConsumerState<ChaiEmpireApp> createState() => _ChaiEmpireAppState();
}

class _ChaiEmpireAppState extends ConsumerState<ChaiEmpireApp> {
  late final AppLifecycleListener _lifecycleListener;
  String? _reconciledUserId;

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onInactive: _onInactive,
      onPause: _onPaused,
      onDetach: _onPaused,
      onResume: _onResumed,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(_runStartupChecks());
    });
  }

  Future<void> _runStartupChecks() async {
    final controller = ref.read(gameControllerProvider.notifier);
    if (!ref.read(supabaseConfiguredProvider)) return;
    await controller.verifyProEntitlementOnLaunch();
    if (!mounted) return;
    final user = ref.read(authRepositoryProvider).currentUser;
    if (user != null) {
      _reconciledUserId = user.userId;
      await controller.handlePostSignIn();
    }
  }

  void _onInactive() {
    ref
        .read(gameControllerProvider.notifier)
        .handleAppBackgrounded(syncCloud: false);
  }

  void _onPaused() {
    ref
        .read(gameControllerProvider.notifier)
        .handleAppBackgrounded(syncCloud: true);
  }

  void _onResumed() {
    ref.read(gameControllerProvider.notifier).handleAppResumed();
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<AuthUser?>>(authUserProvider, (prev, next) {
      final user = next.value;
      if (user == null) {
        _reconciledUserId = null;
        return;
      }
      if (_reconciledUserId == user.userId) return;
      _reconciledUserId = user.userId;
      if (!ref.read(supabaseConfiguredProvider)) return;
      unawaited(ref.read(gameControllerProvider.notifier).handlePostSignIn());
    });

    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    );
  }
}
