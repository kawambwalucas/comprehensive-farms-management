import 'package:local_auth/local_auth.dart';

/// Local device biometrics (fingerprint / Face ID). Firebase session stays separate.
class BiometricService {
  static final LocalAuthentication _local = LocalAuthentication();

  static Future<bool> isAvailable() async {
    try {
      final supported = await _local.isDeviceSupported();
      if (!supported) return false;
      final can = await _local.canCheckBiometrics;
      final auths = await _local.getAvailableBiometrics();
      return can || auths.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> authenticate({required String localizedReason}) async {
    try {
      return await _local.authenticate(
        localizedReason: localizedReason,
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );
    } catch (_) {
      return false;
    }
  }
}
