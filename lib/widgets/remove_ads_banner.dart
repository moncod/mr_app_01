import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/iap_service.dart';
import '../theme/app_theme.dart';

/// A beautiful Material 3 "Remove Ads" promotional banner.
///
/// Shown only when the user has NOT purchased the ad-free upgrade.
/// Listens to [IapService.isAdFreeNotifier] and disappears instantly
/// after a successful purchase — no restart required.
class RemoveAdsBanner extends StatefulWidget {
  const RemoveAdsBanner({super.key});

  @override
  State<RemoveAdsBanner> createState() => _RemoveAdsBannerState();
}

class _RemoveAdsBannerState extends State<RemoveAdsBanner> {
  bool _isPurchasing = false;

  @override
  void initState() {
    super.initState();
    IapService.isAdFreeNotifier.addListener(_onAdFreeChanged);
  }

  void _onAdFreeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    IapService.isAdFreeNotifier.removeListener(_onAdFreeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Hide completely once the user is ad-free
    if (IapService.isAdFree) return const SizedBox.shrink();

    final price = IapService.removeAdsProduct?.price ?? '\$0.99';

    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1A1A2E),
            AppTheme.primaryDark,
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.block_rounded,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),

          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Remove All Ads',
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'One-time purchase. No subscriptions.',
                  style: GoogleFonts.poppins(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // Purchase button
          _isPurchasing
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : GestureDetector(
                  onTap: _onPurchaseTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      price,
                      style: GoogleFonts.poppins(
                        color: AppTheme.primaryDark,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Future<void> _onPurchaseTap() async {
    setState(() => _isPurchasing = true);

    final success = await IapService.purchaseRemoveAds();

    if (mounted) {
      setState(() => _isPurchasing = false);
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.info_outline_rounded,
                    color: Colors.white, size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Purchase unavailable. Please try again later.',
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontSize: 13),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF6B6B8A),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    }
  }
}
