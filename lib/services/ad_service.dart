// import 'dart:io';
// import 'package:flutter/foundation.dart';
// import 'package:google_mobile_ads/google_mobile_ads.dart';
// import 'iap_service.dart';

// /// Manages Google AdMob initialization, banner ads, and interstitial ads.
// ///
// /// Uses Google's official test Ad Unit IDs during development.
// /// Replace [_androidBannerAdUnitId], [_iosBannerAdUnitId],
// /// [_androidInterstitialAdUnitId], and [_iosInterstitialAdUnitId]
// /// with your real Ad Unit IDs before publishing to production.
// class AdService {
//   AdService._();

//   // ── Test Ad Unit IDs (Google's official test IDs) ─────────────────────────
//   // These are safe to use in development — they never charge real money.

//   static const String _androidBannerAdUnitId =
//       'ca-app-pub-3940256099942544/6300978111';
//   static const String _iosBannerAdUnitId =
//       'ca-app-pub-3940256099942544/2934735716';

//   static const String _androidInterstitialAdUnitId =
//       'ca-app-pub-3940256099942544/1033173712';
//   static const String _iosInterstitialAdUnitId =
//       'ca-app-pub-3940256099942544/4411468910';

//   // ── Resolved Ad Unit IDs ──────────────────────────────────────────────────

//   static String get bannerAdUnitId =>
//       Platform.isAndroid ? _androidBannerAdUnitId : _iosBannerAdUnitId;

//   static String get interstitialAdUnitId => Platform.isAndroid
//       ? _androidInterstitialAdUnitId
//       : _iosInterstitialAdUnitId;

//   // ── State ─────────────────────────────────────────────────────────────────

//   static bool _initialized = false;
//   static InterstitialAd? _interstitialAd;
//   static bool _isInterstitialAdReady = false;

//   // ── Initialization ────────────────────────────────────────────────────────

//   /// Initializes the Mobile Ads SDK.
//   /// Must be called once before any ads are loaded (e.g., in [main]).
//   static Future<void> init() async {
//     if (_initialized) return;
//     await MobileAds.instance.initialize();
//     _initialized = true;
//     debugPrint('[AdService] MobileAds initialized.');
//     // Pre-load the first interstitial ad
//     loadInterstitialAd();
//   }

//   // ── Banner Ad ─────────────────────────────────────────────────────────────

//   /// Creates and returns a new [BannerAd] instance.
//   /// The caller is responsible for calling [BannerAd.dispose] when done.
//   static BannerAd createBannerAd() {
//     return BannerAd(
//       adUnitId: bannerAdUnitId,
//       size: AdSize.banner,
//       request: const AdRequest(),
//       listener: BannerAdListener(
//         onAdLoaded: (ad) =>
//             debugPrint('[AdService] Banner ad loaded: ${ad.adUnitId}'),
//         onAdFailedToLoad: (ad, error) {
//           debugPrint('[AdService] Banner ad failed: $error');
//           ad.dispose();
//         },
//         onAdOpened: (ad) => debugPrint('[AdService] Banner ad opened.'),
//         onAdClosed: (ad) => debugPrint('[AdService] Banner ad closed.'),
//       ),
//     );
//   }

//   // ── Interstitial Ad ───────────────────────────────────────────────────────

//   /// Loads an interstitial ad and stores it for later display.
//   static void loadInterstitialAd() {
//     InterstitialAd.load(
//       adUnitId: interstitialAdUnitId,
//       request: const AdRequest(),
//       adLoadCallback: InterstitialAdLoadCallback(
//         onAdLoaded: (ad) {
//           _interstitialAd = ad;
//           _isInterstitialAdReady = true;
//           debugPrint('[AdService] Interstitial ad loaded.');

//           _interstitialAd!.fullScreenContentCallback =
//               FullScreenContentCallback(
//             onAdDismissedFullScreenContent: (ad) {
//               debugPrint('[AdService] Interstitial dismissed.');
//               ad.dispose();
//               _interstitialAd = null;
//               _isInterstitialAdReady = false;
//               // Pre-load the next one
//               loadInterstitialAd();
//             },
//             onAdFailedToShowFullScreenContent: (ad, error) {
//               debugPrint('[AdService] Interstitial failed to show: $error');
//               ad.dispose();
//               _interstitialAd = null;
//               _isInterstitialAdReady = false;
//               loadInterstitialAd();
//             },
//           );
//         },
//         onAdFailedToLoad: (error) {
//           debugPrint('[AdService] Interstitial failed to load: $error');
//           _isInterstitialAdReady = false;
//         },
//       ),
//     );
//   }

//   /// Shows the interstitial ad if it is ready AND the user is not ad-free.
//   /// Returns [true] if the ad was shown, [false] otherwise.
//   static bool showInterstitialAd() {
//     // Respect the user's ad-free purchase — never show ads to paying users.
//     if (IapService.isAdFree) {
//       debugPrint('[AdService] User is ad-free. Skipping interstitial.');
//       return false;
//     }
//     if (_isInterstitialAdReady && _interstitialAd != null) {
//       _interstitialAd!.show();
//       return true;
//     }
//     debugPrint('[AdService] Interstitial ad not ready yet.');
//     return false;
//   }

//   /// Whether an interstitial ad is currently loaded and ready to show.
//   static bool get isInterstitialAdReady => _isInterstitialAdReady;

//   // ── Cleanup ───────────────────────────────────────────────────────────────

//   /// Disposes any loaded interstitial ad. Call on app dispose.
//   static void dispose() {
//     _interstitialAd?.dispose();
//     _interstitialAd = null;
//     _isInterstitialAdReady = false;
//   }
// }
