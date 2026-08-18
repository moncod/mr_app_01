// import 'package:flutter/material.dart';
// import 'package:google_mobile_ads/google_mobile_ads.dart';
// import '../services/ad_service.dart';
// import '../services/iap_service.dart';

// /// A self-contained widget that loads and displays a Google AdMob Banner Ad.
// ///
// /// Automatically hides itself when the user has purchased the "Remove Ads"
// /// IAP. Listens to [IapService.isAdFreeNotifier] so it reacts instantly
// /// when a purchase completes — no app restart required.
// ///
// /// Automatically disposes the [BannerAd] when removed from the widget tree.
// class BannerAdWidget extends StatefulWidget {
//   const BannerAdWidget({super.key});

//   @override
//   State<BannerAdWidget> createState() => _BannerAdWidgetState();
// }

// class _BannerAdWidgetState extends State<BannerAdWidget> {
//   BannerAd? _bannerAd;
//   bool _isAdLoaded = false;

//   @override
//   void initState() {
//     super.initState();
//     // React to IAP state changes (e.g., purchase completes while app is open)
//     IapService.isAdFreeNotifier.addListener(_onAdFreeChanged);
//     // Only load the ad if the user is not already ad-free
//     if (!IapService.isAdFree) {
//       _loadAd();
//     }
//   }

//   void _onAdFreeChanged() {
//     if (IapService.isAdFree && mounted) {
//       // User just purchased — dispose the banner immediately
//       setState(() {
//         _bannerAd?.dispose();
//         _bannerAd = null;
//         _isAdLoaded = false;
//       });
//     }
//   }

//   void _loadAd() {
//     final ad = AdService.createBannerAd();
//     ad.load().then((_) {
//       if (mounted && !IapService.isAdFree) {
//         setState(() {
//           _bannerAd = ad;
//           _isAdLoaded = true;
//         });
//       } else {
//         ad.dispose();
//       }
//     });
//   }

//   @override
//   void dispose() {
//     IapService.isAdFreeNotifier.removeListener(_onAdFreeChanged);
//     _bannerAd?.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     // Return zero-height widget when user is ad-free
//     if (IapService.isAdFree || !_isAdLoaded || _bannerAd == null) {
//       return const SizedBox.shrink();
//     }

//     return Container(
//       width: _bannerAd!.size.width.toDouble(),
//       height: _bannerAd!.size.height.toDouble(),
//       alignment: Alignment.center,
//       child: AdWidget(ad: _bannerAd!),
//     );
//   }
// }
