import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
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

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onPause: _saveOnBackground,
      onDetach: _saveOnBackground,
    );
  }

  void _saveOnBackground() {
    unawaited(ref.read(gameControllerProvider.notifier).saveNow());
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    );
  }
}
