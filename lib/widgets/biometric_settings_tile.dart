import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// A settings tile with a toggle to enable/disable the biometric app lock.
/// Designed to be dropped anywhere in the UI (e.g. HomeScreen header area).
class BiometricSettingsTile extends StatefulWidget {
  const BiometricSettingsTile({super.key});

  @override
  State<BiometricSettingsTile> createState() => _BiometricSettingsTileState();
}

class _BiometricSettingsTileState extends State<BiometricSettingsTile> {
  late bool _isEnabled;
  bool _biometricAvailable = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _isEnabled = AuthService.isLockEnabled;
    _checkAvailability();
  }

  Future<void> _checkAvailability() async {
    final available = await AuthService.isBiometricAvailable();
    if (mounted) setState(() => _biometricAvailable = available);
  }

  Future<void> _toggle(bool value) async {
    if (_loading) return;

    // When enabling, verify biometrics first so the user knows it works
    if (value) {
      setState(() => _loading = true);
      final success = await AuthService.authenticate();
      setState(() => _loading = false);

      if (!success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Authentication failed. Lock not enabled.',
                style: GoogleFonts.poppins(fontSize: 13),
              ),
              backgroundColor: const Color(0xFFFF6B6B),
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
    if (mounted) setState(() => _isEnabled = value);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value
                ? '🔒 App lock enabled'
                : '🔓 App lock disabled',
            style: GoogleFonts.poppins(fontSize: 13),
          ),
          backgroundColor: value
              ? AppTheme.primaryColor
              : const Color(0xFF8D99AE),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // ── Icon ──────────────────────────────────────────────────────────────
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: _isEnabled
                  ? AppTheme.primaryColor.withValues(alpha: 0.12)
                  : const Color(0xFFF0F0F8),
              borderRadius: BorderRadius.circular(12),
            ),
            child: _loading
                ? Padding(
                    padding: const EdgeInsets.all(10),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.primaryColor,
                    ),
                  )
                : Icon(
                    _isEnabled
                        ? Icons.lock_rounded
                        : Icons.lock_open_rounded,
                    size: 20,
                    color: _isEnabled
                        ? AppTheme.primaryColor
                        : const Color(0xFF9A9AB0),
                  ),
          ),
          const SizedBox(width: 14),

          // ── Labels ────────────────────────────────────────────────────────────
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Biometric Lock',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1A1A2E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _biometricAvailable
                      ? (_isEnabled
                          ? 'Face ID / Fingerprint enabled'
                          : 'Tap to enable Face ID / Fingerprint')
                      : 'Not available on this device',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: const Color(0xFF9A9AB0),
                  ),
                ),
              ],
            ),
          ),

          // ── Toggle ────────────────────────────────────────────────────────────
          Switch.adaptive(
            value: _isEnabled,
            onChanged: _biometricAvailable && !_loading ? _toggle : null,
            activeThumbColor: Colors.white,
            activeTrackColor: AppTheme.primaryColor,
          ),
        ],
      ),
    );
  }
}
