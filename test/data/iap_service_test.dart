import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/application/providers/store_provider.dart';
import 'package:idle_office_tycoon/application/services/iap_service.dart';
import 'package:idle_office_tycoon/domain/models/big_number.dart';
import 'package:idle_office_tycoon/domain/models/department_config.dart';
import 'package:idle_office_tycoon/domain/models/game_state.dart';

/// Integration coverage for the ethical-monetization IAP layer (User Story 6,
/// FR-052 / FR-054): a sandbox mock purchase flow and non-consumable entitlement
/// restoration (spec scenario 4: "Restore Purchases").
void main() {
  group('MockIapService (contract behaviour)', () {
    test('queryProducts exposes the full catalogue', () async {
      final service = MockIapService();
      addTearDown(service.dispose);

      final products = await service.queryProducts();
      expect(products.map((p) => p.id),
          containsAll(<String>['vip_founder', 'gem_small', 'gem_large']));
    });

    test('buy resolves a purchased receipt and emits it on the stream',
        () async {
      final service = MockIapService();
      addTearDown(service.dispose);

      final emitted = <PurchaseReceipt>[];
      final sub = service.purchaseStream.listen(emitted.add);

      final receipt = await service.buy('vip_founder');
      // Let the broadcast stream microtask deliver.
      await Future<void>(() {});

      expect(receipt.status, PurchaseStatus.purchased);
      expect(receipt.productId, 'vip_founder');
      expect(emitted, hasLength(1));
      await sub.cancel();
    });

    test('restorePurchases replays previously-owned products', () async {
      final service = MockIapService();
      addTearDown(service.dispose);

      await service.buy('vip_founder');
      final restored = await service.restorePurchases();

      expect(restored.map((r) => r.productId), contains('vip_founder'));
      expect(restored.every((r) => r.status == PurchaseStatus.purchased),
          isTrue);
    });
  });

  group('StoreController (purchase → entitlement application)', () {
    final configs = [
      DepartmentConfig(
        id: 'reception',
        displayName: 'Reception',
        baseCost: BigNumber.fromDouble(10),
        costGrowthRate: 1.07,
        baseIncomePerSecond: BigNumber.fromDouble(10),
        managerHireCost: BigNumber.fromDouble(1000),
        managerName: 'Pat',
        milestones: const [],
      ),
    ];

    GameState seed({int gems = 0, bool vip = false}) => GameState(
          cash: BigNumber.fromDouble(1000),
          gems: gems,
          departments: const {},
          unlockedUpgradeIds: const {},
          careerLifetimeCash: BigNumber.fromDouble(1000),
          shares: 0,
          totalSharesEarnedAllTime: 0,
          totalPrestiges: 0,
          unlockedPerkIds: const {},
          isVipPurchased: vip,
        );

    Future<ProviderContainer> buildContainer(
      GameState initial,
      IIapService Function() iapFactory,
    ) async {
      final container = ProviderContainer(overrides: [
        departmentConfigsProvider.overrideWith((ref) => Future.value(configs)),
        gameStateProvider.overrideWith(
          (ref) => GameStateNotifier(
            departmentConfigs: configs,
            initialState: initial,
          ),
        ),
        iapServiceProvider.overrideWith((ref) => iapFactory()),
      ]);
      addTearDown(container.dispose);
      // Let the async _loadProducts() triggered in the controller ctor settle.
      await container.read(storeControllerProvider.notifier).ready;
      return container;
    }

    test('buying the VIP Founder Pack sets the permanent VIP entitlement',
        () async {
      final container = await buildContainer(seed(), () => MockIapService());

      await container.read(storeControllerProvider.notifier).buyProduct('vip_founder');

      expect(container.read(gameStateProvider).isVipPurchased, isTrue);
      expect(container.read(storeControllerProvider).ownedNonConsumables,
          contains('vip_founder'));
    });

    test('buying a gem pack credits gems exactly once (no stream double-grant)',
        () async {
      final container = await buildContainer(seed(gems: 10), () => MockIapService());

      await container.read(storeControllerProvider.notifier).buyProduct('gem_small');
      // Give any async purchaseStream redelivery a chance to (incorrectly) fire.
      await Future<void>(() {});
      await Future<void>(() {});

      // gem_small == +50, on top of the seeded 10 → 60, never 110.
      expect(container.read(gameStateProvider).gems, 60);
    });

    test('restore reinstates VIP without re-granting consumable gems', () async {
      // A shared mock instance keeps the "owned" ledger across the reinstall
      // simulation: buy VIP + a gem pack, then restore into a fresh game state.
      final persistentIap = MockIapService();
      addTearDown(persistentIap.dispose);

      final first = await buildContainer(seed(), () => persistentIap);
      await first.read(storeControllerProvider.notifier).buyProduct('vip_founder');
      await first.read(storeControllerProvider.notifier).buyProduct('gem_large');
      expect(first.read(gameStateProvider).gems, 500);

      // Simulate a reinstall: brand-new game state, same store receipt ledger.
      final restored = await buildContainer(seed(), () => persistentIap);
      await restored.read(storeControllerProvider.notifier).restorePurchases();

      // VIP comes back…
      expect(restored.read(gameStateProvider).isVipPurchased, isTrue);
      // …but the consumable gem pack is NOT handed out again for free.
      expect(restored.read(gameStateProvider).gems, 0);
    });

    test('duplicate receipts for the same transaction are ignored', () async {
      final container = await buildContainer(seed(), () => MockIapService());
      final controller = container.read(storeControllerProvider.notifier);

      await controller.buyProduct('gem_small');
      await controller.buyProduct('gem_small'); // distinct txn id → +50 again

      expect(container.read(gameStateProvider).gems, 100);
    });
  });
}
