import 'package:local_auth/local_auth.dart';
import 'hive_service.dart';

/// Manages biometric authentication and the "app lock" preference.
///
/// Preference storage is delegated to [HiveService.settingsBox] so that all
/// persistent settings live in a single, well-known Hive box.
class AuthService {
  AuthService._();

  static final LocalAuthentication _auth = LocalAuthentication();

  // ── Initialisation ────────────────────────────────────────────────────────

  /// Must be called after [HiveService.init] during app startup.
  /// The settings box is already opened by [HiveService], so this is a no-op
  /// kept for API compatibility.
  static Future<void> init() async {
    // HiveService.init() already opens the settings box — nothing extra needed.
  }

  // ── Preference ────────────────────────────────────────────────────────────

  /// Whether the biometric app lock is currently enabled.
  static bool get isLockEnabled => HiveService.isBiometricLockEnabled;

  /// Persists the lock preference.
  static Future<void> setLockEnabled(bool value) =>
      HiveService.setBiometricLockEnabled(value);

  // ── Device capability ─────────────────────────────────────────────────────

  /// Returns `true` if the device supports biometric authentication
  /// (fingerprint, face, or iris) **and** has at least one enrolled biometric.
  static Future<bool> isBiometricAvailable() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isDeviceSupported = await _auth.isDeviceSupported();
      if (!canCheck || !isDeviceSupported) return false;

      final available = await _auth.getAvailableBiometrics();
      return available.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  // ── Authentication ────────────────────────────────────────────────────────

  /// Prompts the user for biometric authentication.
  /// Returns `true` on success, `false` on failure or cancellation.
  static Future<bool> authenticate() async {
    try {
      return await _auth.authenticate(
        localizedReason:
            'We use Face ID to securely lock and unlock your expense reports.',
        biometricOnly: false, // Allow device PIN/passcode as fallback
        persistAcrossBackgrounding: true, // Keep authentication active across backgrounding
      );
    } on LocalAuthException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
