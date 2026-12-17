import 'package:chai_tycoon/app/app.dart';
import 'package:chai_tycoon/core/providers/clock_provider.dart';
import 'package:chai_tycoon/core/providers/service_providers.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'ChaiEmpireApp renders Main Game / Stall UI, handles taps, and switches tabs',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            clockProvider.overrideWithValue(FakeClock()),
            storageServiceProvider.overrideWithValue(MemoryStorageService()),
          ],
          child: const ChaiEmpireApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Main Game / Stall UI elements
      expect(find.text('THE STREET CHAI TYCOON'), findsOneWidget);
      expect(find.text('Chai Empire'), findsOneWidget);
      expect(find.text('TAP THE STALL'), findsOneWidget);
      expect(find.text('TAP TO BREW'), findsOneWidget);
      expect(find.text('COMBO'), findsOneWidget);
      expect(find.text('0/10'), findsOneWidget);
      expect(find.text('Mumbai - Stall 1/5'), findsOneWidget);
      expect(find.text('Watch Ad: 2x Earnings for 10 min'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('+0 / sec'), findsOneWidget);

      // Bottom navigation tabs
      expect(find.text('Stall'), findsOneWidget);
      expect(find.text('Upgrades'), findsOneWidget);
      expect(find.text('Franchise'), findsOneWidget);
      expect(find.text('Awards'), findsOneWidget);

      // Tapping TAP TO BREW updates coin balance and combo counter.
      await tester.tap(find.text('TAP TO BREW'));
      await tester.pump();
      expect(find.text('1'), findsOneWidget);
      expect(find.text('1/10'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 750));

      // Opening Boosts & Shop from the rewarded ad banner.
      await tester.tap(find.text('Watch Ad: 2x Earnings for 10 min'));
      await tester.pumpAndSettle();
      expect(find.text('Boosts & Shop'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Opening Settings from the HUD settings icon button.
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Switching to Upgrades tab and verifying Paper UI + purchasing.
      await tester.tap(find.text('Upgrades'));
      await tester.pumpAndSettle();
      expect(find.text('UPGRADE SHOP'), findsOneWidget);
      expect(find.text('Better Stove'), findsOneWidget);
      expect(find.text('Chai Masala'), findsOneWidget);

      await tester.tap(find.text('Helpers'));
      await tester.pumpAndSettle();
      expect(find.text('Helper Ramesh'), findsOneWidget);
      expect(find.text('Delivery Boy'), findsOneWidget);

      await tester.tap(find.text('Stalls'));
      await tester.pumpAndSettle();
      expect(find.text('Second Cart'), findsOneWidget);
      expect(find.text('Neon Sign'), findsOneWidget);

      await tester.tap(find.text('Tap Power'));
      await tester.pumpAndSettle();

      // Switch back to Stall tab, earn 15 coins, then buy Better Stove.
      await tester.tap(find.text('Stall'));
      await tester.pumpAndSettle();
      for (var i = 0; i < 15; i++) {
        await tester.tap(find.text('TAP TO BREW'));
        await tester.pump();
      }
      await tester.pump(const Duration(milliseconds: 750));

      await tester.tap(find.text('Upgrades'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BUY').first);
      await tester.pumpAndSettle();
      expect(find.text('Lv. 1'), findsOneWidget);

      await tester.tap(find.text('Franchise'));
      await tester.pumpAndSettle();
      expect(
        find.text('Expand globally for permanent multiplier points & perks.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Awards'));
      await tester.pumpAndSettle();
      expect(
        find.text('10 milestone achievements with coin rewards.'),
        findsOneWidget,
      );
    },
  );
}
