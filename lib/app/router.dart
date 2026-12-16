import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/achievements/presentation/awards_screen.dart';
import '../features/boosts/presentation/boosts_sheet.dart';
import '../features/franchise/presentation/franchise_screen.dart';
import '../features/offline_earnings/presentation/welcome_back_dialog.dart';
import '../features/settings/presentation/settings_screen.dart';
import '../features/shell/presentation/main_shell_screen.dart';
import '../features/stall/presentation/stall_screen.dart';
import '../features/upgrades/presentation/upgrades_screen.dart';

abstract final class AppRoutes {
  static const String stall = '/stall';
  static const String upgrades = '/upgrades';
  static const String franchise = '/franchise';
  static const String awards = '/awards';
}

/// Only the 4 top-level tabs are go_router routes; dialogs/sheets are imperative.
final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: AppRoutes.stall,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScreen(
            navigationShell: navigationShell,
            onOpenBoosts: showBoostsSheet,
            onOpenSettings: showSettingsDialog,
            onShowOfflineEarnings: showWelcomeBackDialog,
          );
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.stall,
                builder: (context, state) => const StallScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.upgrades,
                builder: (context, state) => const UpgradesScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.franchise,
                builder: (context, state) => const FranchiseScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.awards,
                builder: (context, state) => const AwardsScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
