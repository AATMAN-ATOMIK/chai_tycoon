import 'package:chai_tycoon/app/app.dart';
import 'package:chai_tycoon/core/providers/clock_provider.dart';
import 'package:chai_tycoon/core/providers/service_providers.dart';
import 'package:chai_tycoon/core/services/storage/memory_storage_service.dart';
import 'package:chai_tycoon/core/utils/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('ChaiEmpireApp renders 4-tab shell and switches tabs', (tester) async {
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

    expect(find.text('Chai Stall'), findsOneWidget);
    expect(find.text('Stall'), findsOneWidget);
    expect(find.text('Upgrades'), findsOneWidget);
    expect(find.text('Franchise'), findsOneWidget);
    expect(find.text('Awards'), findsOneWidget);

    await tester.tap(find.text('Upgrades'));
    await tester.pumpAndSettle();
    expect(find.text('Stoves, helpers, delivery boys, carts, and neon signs.'), findsOneWidget);

    await tester.tap(find.text('Franchise'));
    await tester.pumpAndSettle();
    expect(find.text('Expand globally for permanent multiplier points & perks.'), findsOneWidget);

    await tester.tap(find.text('Awards'));
    await tester.pumpAndSettle();
    expect(find.text('10 milestone achievements with coin rewards.'), findsOneWidget);
  });
}
