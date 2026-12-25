import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:idle_office_tycoon/application/providers/game_state_provider.dart';
import 'package:idle_office_tycoon/application/services/iap_service.dart';

/// Riverpod binding for the IAP service. Production overrides with the real
/// `in_app_purchase` wrapper; tests and offline mode use [MockIapService].
final iapServiceProvider = Provider<IIapService>((_) => MockIapService());

/// Immutable state exposed to the Storefront UI.
class StoreState {
  final List<IapProduct> products;
  final Set<String> ownedNonConsumables;
  final bool isLoading;
  final bool isPurchasing;
  final String? lastError;

  const StoreState({
    this.products = const [],
    this.ownedNonConsumables = const {},
    this.isLoading = true,
    this.isPurchasing = false,
    this.lastError,
  });

  StoreState copyWith({
    List<IapProduct>? products,
    Set<String>? ownedNonConsumables,
    bool? isLoading,
    bool? isPurchasing,
    String? lastError,
    bool clearError = false,
  }) =>
      StoreState(
        products: products ?? this.products,
        ownedNonConsumables: ownedNonConsumables ?? this.ownedNonConsumables,
        isLoading: isLoading ?? this.isLoading,
        isPurchasing: isPurchasing ?? this.isPurchasing,
        lastError: clearError ? null : (lastError ?? this.lastError),
      );
}

/// Application-service controller for in-app purchases and entitlements
/// (User Story 6, FR-052/054).
///
/// Owns the purchase flow and maps receipts to game mutations. Non-consumable
/// entitlements (VIP) are recorded on [GameState.isVipPurchased] and survive
/// IPO resets. Consumable gem packs credit [GameState.gems] immediately.
class StoreController extends StateNotifier<StoreState> {
  StoreController(this._ref) : super(const StoreState()) {
    _loadFuture = _loadProducts();
    _subscription = _ref.read(iapServiceProvider).purchaseStream.listen(_onReceipt);
  }

  final Ref _ref;
  StreamSubscription<PurchaseReceipt>? _subscription;
  late final Future<void> _loadFuture;

  /// Completes once the product catalogue has been queried and [StoreState]
  /// is ready for display. The UI can `await` this before un-dimming buttons.
  Future<void> get ready => _loadFuture;

  /// Transaction ids already granted. Guards against double-crediting when the
  /// same receipt arrives both synchronously from [buyProduct] and again via
  /// the asynchronous [purchaseStream] (the real SDK can re-deliver events).
  final Set<String> _processedTransactionIds = <String>{};

  /// Product ids that are non-consumable and persist across reinstalls.
  static const _nonConsumables = {'vip_founder'};

  /// Maps product id → gem quantity for consumable gem packs.
  static const _gemPacks = {'gem_small': 50, 'gem_large': 500};

  Future<void> _loadProducts() async {
    try {
      final products = await _ref.read(iapServiceProvider).queryProducts();
      state = state.copyWith(
        products: products,
        isLoading: false,
        ownedNonConsumables: _ref.read(gameStateProvider).isVipPurchased
            ? {'vip_founder'}
            : const {},
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, lastError: e.toString());
    }
  }

  /// Initiates a purchase flow for [productId]. UI should disable the button
  /// while [isPurchasing] is true.
  Future<void> buyProduct(String productId) async {
    state = state.copyWith(isPurchasing: true, clearError: true);
    try {
      final receipt = await _ref.read(iapServiceProvider).buy(productId);
      _applyReceipt(receipt);
    } catch (e) {
      state = state.copyWith(isPurchasing: false, lastError: e.toString());
    }
  }

  /// Reinstates non-consumable entitlements from the store receipt provider
  /// (spec scenario 4: "Restore Purchases").
  Future<void> restorePurchases() async {
    state = state.copyWith(isPurchasing: true, clearError: true);
    try {
      final receipts = await _ref.read(iapServiceProvider).restorePurchases();
      // Only non-consumable entitlements are reinstated on restore; replaying a
      // consumable gem pack would wrongly hand out free gems a second time.
      for (final r in receipts) {
        if (_nonConsumables.contains(r.productId)) _applyReceipt(r);
      }
      state = state.copyWith(isPurchasing: false);
    } catch (e) {
      state = state.copyWith(isPurchasing: false, lastError: e.toString());
    }
  }

  void _onReceipt(PurchaseReceipt receipt) => _applyReceipt(receipt);

  /// Grants the entitlement described by [receipt], idempotently.
  void _applyReceipt(PurchaseReceipt receipt) {
    if (receipt.status != PurchaseStatus.purchased) return;

    // Deduplicate by transaction id so a receipt delivered through both the
    // direct buy path and the purchase stream is only ever applied once.
    if (receipt.transactionId.isNotEmpty &&
        !_processedTransactionIds.add(receipt.transactionId)) {
      return;
    }

    final id = receipt.productId;
    if (_nonConsumables.contains(id)) {
      if (id == 'vip_founder' &&
          !_ref.read(gameStateProvider).isVipPurchased) {
        _ref.read(gameStateProvider.notifier).grantVip();
      }
      state = state.copyWith(
        ownedNonConsumables: {...state.ownedNonConsumables, id},
        isPurchasing: false,
      );
    } else if (_gemPacks.containsKey(id)) {
      _ref.read(gameStateProvider.notifier).grantGems(_gemPacks[id]!);
      state = state.copyWith(isPurchasing: false);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final storeControllerProvider =
    StateNotifierProvider<StoreController, StoreState>((ref) {
  return StoreController(ref);
});
