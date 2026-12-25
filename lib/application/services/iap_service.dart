import 'dart:async';

/// Purchase status from the billing back-end.
enum PurchaseStatus { purchased, pending, refunded, error }

/// An in-app product listing displayed in the Storefront UI.
class IapProduct {
  final String id;
  final String title;
  final String description;
  final String priceLabel; // pre-formatted by the store (e.g. "$2.99")

  const IapProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.priceLabel,
  });
}

/// Catalogue of the game's non-consumable and consumable products.
/// Real prices are resolved from the store SDK at runtime; these serve as
/// fallbacks for offline / mock mode.
const kIapCatalogue = <IapProduct>[
  IapProduct(
    id: 'vip_founder',
    title: 'VIP Founder Pack',
    description: 'No ads ever + permanent +10% income speed',
    priceLabel: 'Not available',
  ),
  IapProduct(
    id: 'gem_small',
    title: 'Handful of Gems',
    description: '50 Gems',
    priceLabel: 'Not available',
  ),
  IapProduct(
    id: 'gem_large',
    title: 'Briefcase of Gems',
    description: '500 Gems',
    priceLabel: 'Not available',
  ),
];

/// Purchase receipt returned after a successful transaction.
class PurchaseReceipt {
  final String productId;
  final PurchaseStatus status;
  final String transactionId;

  const PurchaseReceipt({
    required this.productId,
    required this.status,
    this.transactionId = '',
  });
}

/// Abstract contract for in-app purchase / billing (User Story 6, FR-052/054).
///
/// Production wiring targets the `in_app_purchase` package + Google Play
/// billing; tests and offline fallback inject [MockIapService]. The game
/// applies entitlements via callbacks — never blocking core gameplay behind
/// purchase walls (ethical monetisation principle).
abstract class IIapService {
  /// Lists available products with store-formatted prices.
  Future<List<IapProduct>> queryProducts();

  /// Initiates a purchase flow for [productId]. Resolves after the platform
  /// purchase-complete event or on error.
  Future<PurchaseReceipt> buy(String productId);

  /// Contacts the store receipt provider to restore previously-purchased
  /// non-consumable entitlements (spec scenario 4).
  Future<List<PurchaseReceipt>> restorePurchases();

  /// Stream of purchase-status updates (purchased / refunded) that the IAP
  /// provider listens to in order to grant/revocate entitlements.
  Stream<PurchaseReceipt> get purchaseStream;
}

/// Fully deterministic mock for tests and offline play. Purchases resolve
/// immediately; [restorePurchases] replays previously-bought product ids.
class MockIapService implements IIapService {
  final Set<String> _owned = <String>{};
  final _controller = StreamController<PurchaseReceipt>.broadcast();

  /// Products the mock pretends exist in the store.
  final List<IapProduct> catalogue;

  MockIapService({this.catalogue = kIapCatalogue});

  @override
  Future<List<IapProduct>> queryProducts() async => catalogue;

  @override
  Future<PurchaseReceipt> buy(String productId) async {
    final receipt = PurchaseReceipt(
      productId: productId,
      status: PurchaseStatus.purchased,
      transactionId: 'mock_txn_${productId}_${_owned.length}',
    );
    _owned.add(productId);
    _controller.add(receipt);
    return receipt;
  }

  @override
  Future<List<PurchaseReceipt>> restorePurchases() async {
    return _owned
        .map((id) => PurchaseReceipt(
              productId: id,
              status: PurchaseStatus.purchased,
              transactionId: 'restore_$id',
            ))
        .toList();
  }

  @override
  Stream<PurchaseReceipt> get purchaseStream => _controller.stream;

  void dispose() => _controller.close();
}
