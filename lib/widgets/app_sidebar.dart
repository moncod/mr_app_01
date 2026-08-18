import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../controllers/theme_controller.dart';
import '../services/auth_service.dart';
import '../services/iap_service.dart';
import '../services/local_notification_service.dart';
import '../theme/app_theme.dart';

/// Professional sidebar (Drawer) with settings options:
/// - Language switcher (EN / KM)
/// - Theme switcher (Light / Dark)
/// - Biometric Lock toggle
/// - Remove Ads button
/// - Notifications toggle
class AppSidebar extends StatefulWidget {
  const AppSidebar({super.key});

  @override
  State<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends State<AppSidebar> {
  bool _biometricEnabled = false;
  bool _biometricAvailable = false;
  bool _biometricLoading = false;
  bool _notificationsEnabled = true;
  bool _removeAdsPurchasing = false;

  @override
  void initState() {
    super.initState();
    _biometricEnabled = AuthService.isLockEnabled;
    _checkBiometricAvailability();
    IapService.isAdFreeNotifier.addListener(_onAdFreeChanged);
  }

  @override
  void dispose() {
    IapService.isAdFreeNotifier.removeListener(_onAdFreeChanged);
    super.dispose();
  }

  void _onAdFreeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _checkBiometricAvailability() async {
    final available = await AuthService.isBiometricAvailable();
    if (mounted) setState(() => _biometricAvailable = available);
  }

  Future<void> _toggleBiometric(bool value) async {
    if (_biometricLoading) return;

    if (value) {
      setState(() => _biometricLoading = true);
      final success = await AuthService.authenticate();
      setState(() => _biometricLoading = false);

      if (!success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'auth_failed'.tr(),
                style: GoogleFonts.poppins(fontSize: 13),
              ),
              backgroundColor: AppTheme.expenseColor,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
        return;
      }
    }

    await AuthService.setLockEnabled(value);
    if (mounted) {
      setState(() => _biometricEnabled = value);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value ? 'lock_enabled'.tr() : 'lock_disabled'.tr(),
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          backgroundColor:
              value ? AppTheme.primaryColor : const Color(0xFF8D99AE),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  Future<void> _purchaseRemoveAds() async {
    setState(() => _removeAdsPurchasing = true);
    final success = await IapService.purchaseRemoveAds();
    if (mounted) {
      setState(() => _removeAdsPurchasing = false);
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'purchase_unavailable'.tr(),
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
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

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notificationsEnabled = value);
    if (value) {
      await LocalNotificationService.requestPermissions();
      await LocalNotificationService.scheduleWeeklyReminder();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? AppTheme.darkCard : Colors.white;
    final textColor = isDark ? AppTheme.darkText : const Color(0xFF1A1A2E);
    final subtextColor = isDark ? AppTheme.darkSubtext : const Color(0xFF9A9AB0);
    final dividerColor = isDark ? const Color(0xFF2A2A3E) : const Color(0xFFF0F0F8);

    return Drawer(
      backgroundColor: bgColor,
      child: SafeArea(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────────────────
            _buildHeader(isDark, textColor, subtextColor),
            Divider(color: dividerColor, height: 1),
            // ── Scrollable content ───────────────────────────────────────────────
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  // ── Language Section ─────────────────────────────────────────
                  _buildSectionLabel('language'.tr(), textColor),
                  _buildLanguageSwitcher(isDark, textColor, subtextColor, bgColor),
                  const SizedBox(height: 8),

                  Divider(color: dividerColor, height: 1, indent: 20, endIndent: 20),
                  const SizedBox(height: 8),

                  // ── Theme Section ────────────────────────────────────────────
                  _buildSectionLabel('theme'.tr(), textColor),
                  _buildThemeSwitcher(isDark, textColor, subtextColor),
                  const SizedBox(height: 8),

                  Divider(color: dividerColor, height: 1, indent: 20, endIndent: 20),
                  const SizedBox(height: 8),

                  // ── Security Section ─────────────────────────────────────────
                  _buildSectionLabel('settings'.tr(), textColor),
                  _buildBiometricTile(isDark, textColor, subtextColor),
                  const SizedBox(height: 8),
                  _buildNotificationsTile(isDark, textColor, subtextColor),
                  const SizedBox(height: 8),

                  Divider(color: dividerColor, height: 1, indent: 20, endIndent: 20),
                  const SizedBox(height: 8),

                  // ── Remove Ads ───────────────────────────────────────────────
                  if (!IapService.isAdFree) ...[
                    _buildRemoveAdsTile(isDark, textColor, subtextColor),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),

            // ── Footer ──────────────────────────────────────────────────────────
            Divider(color: dividerColor, height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'app_version'.tr(),
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  color: subtextColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────────

  Widget _buildHeader(bool isDark, Color textColor, Color subtextColor) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryColor, AppTheme.primaryLight],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.account_balance_wallet_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'app_title'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'sidebar_header'.tr(),
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: subtextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Section Label ─────────────────────────────────────────────────────────────

  Widget _buildSectionLabel(String label, Color textColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: AppTheme.primaryColor,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  // ── Language Switcher ─────────────────────────────────────────────────────────

  Widget _buildLanguageSwitcher(
      bool isDark, Color textColor, Color subtextColor, Color bgColor) {
    final currentLocale = context.locale;
    final isEnglish = currentLocale.languageCode == 'en';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCardAlt : const Color(0xFFF8F9FE),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            _buildLangOption(
              label: 'english'.tr(),
              isSelected: isEnglish,
              onTap: () => context.setLocale(const Locale('en')),
              isDark: isDark,
            ),
            _buildLangOption(
              label: 'khmer'.tr(),
              isSelected: !isEnglish,
              onTap: () => context.setLocale(const Locale('km')),
              isDark: isDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLangOption({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.all(4),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.primaryColor : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppTheme.primaryColor.withValues(alpha: 0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    )
                  ]
                : [],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight:
                  isSelected ? FontWeight.w600 : FontWeight.w500,
              color: isSelected
                  ? Colors.white
                  : (isDark ? AppTheme.darkSubtext : const Color(0xFF6B6B8A)),
            ),
          ),
        ),
      ),
    );
  }

  // ── Theme Switcher ────────────────────────────────────────────────────────────

  Widget _buildThemeSwitcher(bool isDark, Color textColor, Color subtextColor) {
    return Consumer<ThemeController>(
      builder: (context, themeCtrl, _) {
        return _buildSettingsTile(
          icon: themeCtrl.isDarkMode
              ? Icons.dark_mode_rounded
              : Icons.light_mode_rounded,
          iconColor: themeCtrl.isDarkMode
              ? const Color(0xFF9D97FF)
              : const Color(0xFFFFBE0B),
          title: themeCtrl.isDarkMode ? 'dark_mode'.tr() : 'light_mode'.tr(),
          subtitle: themeCtrl.isDarkMode
              ? 'light_mode'.tr()
              : 'dark_mode'.tr(),
          isDark: isDark,
          textColor: textColor,
          subtextColor: subtextColor,
          trailing: Switch.adaptive(
            value: themeCtrl.isDarkMode,
            onChanged: (v) => themeCtrl.setDarkMode(v),
            activeTrackColor: AppTheme.primaryColor,
            activeThumbColor: Colors.white,
          ),
        );
      },
    );
  }

  // ── Biometric Tile ────────────────────────────────────────────────────────────

  Widget _buildBiometricTile(
      bool isDark, Color textColor, Color subtextColor) {
    return _buildSettingsTile(
      icon: _biometricEnabled
          ? Icons.lock_rounded
          : Icons.lock_open_rounded,
      iconColor: _biometricEnabled
          ? AppTheme.primaryColor
          : const Color(0xFF9A9AB0),
      title: 'biometric_lock'.tr(),
      subtitle: _biometricAvailable
          ? (_biometricEnabled
              ? 'biometric_enabled_hint'.tr()
              : 'biometric_disabled_hint'.tr())
          : 'biometric_unavailable'.tr(),
      isDark: isDark,
      textColor: textColor,
      subtextColor: subtextColor,
      trailing: _biometricLoading
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppTheme.primaryColor,
              ),
            )
          : Switch.adaptive(
              value: _biometricEnabled,
              onChanged: _biometricAvailable ? _toggleBiometric : null,
              activeTrackColor: AppTheme.primaryColor,
              activeThumbColor: Colors.white,
            ),
    );
  }

  // ── Notifications Tile ────────────────────────────────────────────────────────

  Widget _buildNotificationsTile(
      bool isDark, Color textColor, Color subtextColor) {
    return _buildSettingsTile(
      icon: _notificationsEnabled
          ? Icons.notifications_rounded
          : Icons.notifications_off_rounded,
      iconColor: _notificationsEnabled
          ? const Color(0xFF06D6A0)
          : const Color(0xFF9A9AB0),
      title: 'notifications_toggle'.tr(),
      subtitle: 'notifications_toggle_hint'.tr(),
      isDark: isDark,
      textColor: textColor,
      subtextColor: subtextColor,
      trailing: Switch.adaptive(
        value: _notificationsEnabled,
        onChanged: _toggleNotifications,
        activeTrackColor: const Color(0xFF06D6A0),
        activeThumbColor: Colors.white,
      ),
    );
  }

  // ── Remove Ads Tile ───────────────────────────────────────────────────────────

  Widget _buildRemoveAdsTile(
      bool isDark, Color textColor, Color subtextColor) {
    final price = IapService.removeAdsProduct?.price ?? '\$0.99';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: GestureDetector(
        onTap: _removeAdsPurchasing ? null : _purchaseRemoveAds,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A1A2E), AppTheme.primaryDark],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppTheme.primaryColor.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.block_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'remove_ads'.tr(),
                      style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'remove_ads_subtitle'.tr(),
                      style: GoogleFonts.poppins(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _removeAdsPurchasing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        price,
                        style: GoogleFonts.poppins(
                          color: AppTheme.primaryDark,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Generic Settings Tile ─────────────────────────────────────────────────────

  Widget _buildSettingsTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool isDark,
    required Color textColor,
    required Color subtextColor,
    required Widget trailing,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCardAlt : const Color(0xFFF8F9FE),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      color: subtextColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}
