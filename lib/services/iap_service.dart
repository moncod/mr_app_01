import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Manages In-App Purchases for the "Remove Ads" one-time purchase.
///
/// The purchase state is persisted in a Hive box so the app remembers
/// the user's ad-free status across restarts without requiring a network call.
///
/// Usage:
///   - Call [IapService.init()] in main() after HiveService.init()
///   - Listen to [isAdFreeNotifier] for reactive UI updates
///   - Call [IapService.purchaseRemoveAds()] to trigger the checkout flow
///   - Call [IapService.restorePurchases()] to restore on a new device
class IapService {
  IapService._();

  // ── Product ID ────────────────────────────────────────────────────────────
  // Replace with your real product ID from Google Play / App Store Connect.
  static const String removeAdsProductId = 'remove_ads';

  // ── Hive persistence ──────────────────────────────────────────────────────
  static const String _boxName = 'iap_prefs';
  static const String _adFreeKey = 'is_ad_free';

  // ── State ─────────────────────────────────────────────────────────────────
  static final ValueNotifier<bool> isAdFreeNotifier = ValueNotifier(false);
  static bool get isAdFree => isAdFreeNotifier.value;

  static ProductDetails? _removeAdsProduct;
  static ProductDetails? get removeAdsProduct => _removeAdsProduct;

  static StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  static bool _initialized = false;

  // ── Initialization ────────────────────────────────────────────────────────

  /// Initializes IAP: loads persisted ad-free state, queries the store for
  /// the product, and starts listening to the purchase update stream.
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    // 1. Load persisted ad-free state from Hive
    final box = await Hive.openBox(_boxName);
    isAdFreeNotifier.value = box.get(_adFreeKey, defaultValue: false) as bool;
    debugPrint('[IapService] isAdFree loaded: ${isAdFreeNotifier.value}');

    // 2. Check if the store is available
    final available = await InAppPurchase.instance.isAvailable();
    if (!available) {
      debugPrint('[IapService] Store not available.');
      return;
    }

    // 3. Listen to purchase updates
    _purchaseSubscription = InAppPurchase.instance.purchaseStream
        .listen(_onPurchaseUpdate, onError: (e) {
      debugPrint('[IapService] Purchase stream error: $e');
    });

    // 4. Query product details
    await _queryProducts();
  }

  // ── Product Query ─────────────────────────────────────────────────────────

  static Future<void> _queryProducts() async {
    final response = await InAppPurchase.instance
        .queryProductDetails({removeAdsProductId});

    if (response.error != null) {
      debugPrint('[IapService] Product query error: ${response.error}');
      return;
    }

    if (response.productDetails.isEmpty) {
      debugPrint('[IapService] No products found for "$removeAdsProductId".');
      return;
    }

    _removeAdsProduct = response.productDetails.first;
    debugPrint(
        '[IapService] Product loaded: ${_removeAdsProduct!.title} '
        '@ ${_removeAdsProduct!.price}');
  }

  // ── Purchase Flow ─────────────────────────────────────────────────────────

  /// Initiates the "Remove Ads" purchase flow.
  ///
  /// **Debug / Mock mode**: When [kDebugMode] is `true` (i.e. running via
  /// `flutter run` without `--release`), the real store sheet is bypassed.
  /// Instead, a 2-second simulated delay is applied, the ad-free state is
  /// persisted to Hive, and [isAdFreeNotifier] is set to `true` — letting you
  /// test the full UI flow (banner disappearing, etc.) without needing real
  /// product IDs configured on Google Play / App Store Connect.
  ///
  /// Returns [false] if the store is unavailable or the product isn't loaded
  /// (release mode only).
  static Future<bool> purchaseRemoveAds() async {
    // ── Debug / Mock path ────────────────────────────────────────────────────
    if (kDebugMode) {
      debugPrint(
          '[IapService] 🛠 DEBUG MODE — simulating "Remove Ads" purchase...');
      await Future.delayed(const Duration(seconds: 2));
      await _grantAdFree();
      debugPrint('[IapService] 🛠 DEBUG MODE — mock purchase complete.');
      return true;
    }

    // ── Production path ──────────────────────────────────────────────────────
    if (_removeAdsProduct == null) {
      debugPrint('[IapService] Product not loaded yet. Retrying query...');
      await _queryProducts();
      if (_removeAdsProduct == null) return false;
    }

    final purchaseParam =
        PurchaseParam(productDetails: _removeAdsProduct!);
    try {
      return await InAppPurchase.instance
          .buyNonConsumable(purchaseParam: purchaseParam);
    } catch (e) {
      debugPrint('[IapService] Purchase error: $e');
      return false;
    }
  }

  /// Restores previous purchases (required by App Store guidelines).
  static Future<void> restorePurchases() async {
    await InAppPurchase.instance.restorePurchases();
  }

  // ── Purchase Update Handler ───────────────────────────────────────────────

  static Future<void> _onPurchaseUpdate(
      List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      debugPrint(
          '[IapService] Purchase update: ${purchase.productID} '
          '— status: ${purchase.status}');

      if (purchase.productID == removeAdsProductId) {
        switch (purchase.status) {
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            await _grantAdFree();
            break;
          case PurchaseStatus.error:
            debugPrint(
                '[IapService] Purchase error: ${purchase.error?.message}');
            break;
          case PurchaseStatus.canceled:
            debugPrint('[IapService] Purchase canceled.');
            break;
          case PurchaseStatus.pending:
            debugPrint('[IapService] Purchase pending...');
            break;
        }
      }

      // Always complete the purchase to avoid re-delivery
      if (purchase.pendingCompletePurchase) {
        await InAppPurchase.instance.completePurchase(purchase);
      }
    }
  }

  // ── Grant Ad-Free ─────────────────────────────────────────────────────────

  /// Persists the ad-free state to Hive and updates the notifier.
  static Future<void> _grantAdFree() async {
    final box = Hive.box(_boxName);
    await box.put(_adFreeKey, true);
    isAdFreeNotifier.value = true;
    debugPrint('[IapService] Ad-free status granted and persisted.');
  }

  // ── Cleanup ───────────────────────────────────────────────────────────────

  static Future<void> dispose() async {
    await _purchaseSubscription?.cancel();
    _purchaseSubscription = null;
  }
}
