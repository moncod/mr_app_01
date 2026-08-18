import 'package:local_auth/local_auth.dart';

/// A dedicated service that wraps the [LocalAuthentication] plugin.
///
/// Responsibilities:
///   - Check whether the device has biometric hardware.
///   - Check whether the user has enrolled at least one biometric credential.
///   - Trigger the native biometric scanner sheet via [authenticateUser].
///
/// This service is intentionally stateless and uses only static members so it
/// can be called from anywhere without needing a provider or singleton setup.
class BiometricAuthService {
  BiometricAuthService._(); // prevent instantiation

  static final LocalAuthentication _auth = LocalAuthentication();

  // ── Hardware capability ───────────────────────────────────────────────────

  /// Returns `true` if the device has biometric hardware (fingerprint sensor,
  /// Face ID camera, iris scanner, etc.) regardless of whether the user has
  /// enrolled any biometrics.
  static Future<bool> hasHardwareSupport() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  // ── Enrollment check ──────────────────────────────────────────────────────

  /// Returns `true` if the device has biometric hardware **and** the user has
  /// enrolled at least one biometric credential (fingerprint, face, etc.).
  ///
  /// Use this to decide whether to show the biometric lock toggle in settings.
  static Future<bool> hasEnrolledBiometrics() async {
    try {
      final canCheck = await _auth.canCheckBiometrics;
      if (!canCheck) return false;

      final enrolled = await _auth.getAvailableBiometrics();
      return enrolled.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Returns the list of [BiometricType]s enrolled on the device.
  /// Returns an empty list if none are available or an error occurs.
  static Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (_) {
      return [];
    }
  }

  // ── Authentication ────────────────────────────────────────────────────────

  /// Presents the native biometric scanner sheet to the user.
  ///
  /// - [reason] is the localised string shown in the system prompt.
  /// - Falls back to the device PIN / password when [biometricOnly] is `false`.
  /// - [stickyAuth] keeps the prompt alive if the user switches apps briefly.
  ///
  /// Returns `true` on successful authentication, `false` on failure or
  /// cancellation. Never throws — all exceptions are caught internally.
  static Future<bool> authenticateUser({
    String reason =
        'We use Face ID to securely lock and unlock your expense reports.',
    bool biometricOnly = false,
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: biometricOnly,
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Cancels any in-progress authentication prompt.
  /// Safe to call even when no prompt is active.
  static Future<void> cancelAuthentication() async {
    try {
      await _auth.stopAuthentication();
    } catch (_) {}
  }
}
