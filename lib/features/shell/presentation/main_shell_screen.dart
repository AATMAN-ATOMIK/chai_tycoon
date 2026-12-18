import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/chai_bottom_nav_bar.dart';
import '../../cloud_save/data/cloud_sync_service.dart';
import '../../cloud_save/presentation/cloud_save_providers.dart';
import '../../cloud_save/presentation/save_conflict_dialog.dart';
import '../../game/domain/offline_calculator.dart';
import '../../game/presentation/game_controller.dart';
import '../../game/presentation/game_providers.dart';

/// Exposes shell-level modal/sheet triggers to child tab screens.
class MainShellScope extends InheritedWidget {
  const MainShellScope({
    required this.onOpenBoosts,
    required this.onOpenSettings,
    required super.child,
    super.key,
  });

  final Future<void> Function(BuildContext context) onOpenBoosts;
  final Future<void> Function(BuildContext context) onOpenSettings;

  static MainShellScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<MainShellScope>();
  }

  @override
  bool updateShouldNotify(MainShellScope oldWidget) {
    return onOpenBoosts != oldWidget.onOpenBoosts ||
        onOpenSettings != oldWidget.onOpenSettings;
  }
}

/// Persistent 4-tab shell displaying the active tab body and custom bottom nav bar.
class MainShellScreen extends ConsumerStatefulWidget {
  const MainShellScreen({
    required this.navigationShell,
    required this.onOpenBoosts,
    required this.onOpenSettings,
    required this.onShowOfflineEarnings,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final Future<void> Function(BuildContext context) onOpenBoosts;
  final Future<void> Function(BuildContext context) onOpenSettings;
  final Future<void> Function(
    BuildContext context,
    OfflineEarningsResult result,
  )
  onShowOfflineEarnings;

  @override
  ConsumerState<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends ConsumerState<MainShellScreen> {
  bool _checkedOfflineDialog = false;
  bool _showingOfflineDialog = false;
  bool _showingConflictDialog = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_checkedOfflineDialog) return;
    _checkedOfflineDialog = true;

    final pending = ref.read(pendingOfflineEarningsProvider);
    if (pending != null && pending.shouldShowDialog) {
      _presentOfflineDialog(pending);
    }
  }

  void _presentOfflineDialog(OfflineEarningsResult result) {
    if (_showingOfflineDialog) return;
    _showingOfflineDialog = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _showingOfflineDialog = false;
        return;
      }
      ref.read(pendingOfflineEarningsProvider.notifier).dismiss();
      try {
        await widget.onShowOfflineEarnings(context, result);
      } finally {
        _showingOfflineDialog = false;
      }
    });
  }

  void _presentConflictDialog(PendingSaveConflict conflict) {
    if (_showingConflictDialog) return;
    _showingConflictDialog = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        _showingConflictDialog = false;
        return;
      }
      try {
        final choice = await showSaveConflictDialog(context, conflict);
        if (!mounted || choice == null) return;
        final controller = ref.read(gameControllerProvider.notifier);
        if (choice == SaveConflictChoice.keepLocal) {
          await controller.resolveSaveConflictUseLocal(conflict);
        } else {
          await controller.resolveSaveConflictUseRemote(conflict);
        }
      } finally {
        _showingConflictDialog = false;
      }
    });
  }

  void _onSelectBranch(int index) {
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<OfflineEarningsResult?>(pendingOfflineEarningsProvider, (
      _,
      next,
    ) {
      if (next != null && next.shouldShowDialog) {
        _presentOfflineDialog(next);
      }
    });
    ref.listen<PendingSaveConflict?>(pendingSaveConflictProvider, (_, next) {
      if (next != null) {
        _presentConflictDialog(next);
      }
    });

    return MainShellScope(
      onOpenBoosts: widget.onOpenBoosts,
      onOpenSettings: widget.onOpenSettings,
      child: Scaffold(
        backgroundColor: AppColors.cream,
        body: SafeArea(bottom: false, child: widget.navigationShell),
        bottomNavigationBar: ChaiBottomNavBar(
          selectedIndex: widget.navigationShell.currentIndex,
          onSelected: _onSelectBranch,
        ),
      ),
    );
  }
}
