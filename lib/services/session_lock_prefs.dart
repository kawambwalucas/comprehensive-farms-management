import 'package:shared_preferences/shared_preferences.dart';

class SessionLockPrefs {
  static const _kBiometricUnlock = 'agricore_biometric_unlock_enabled';
  static const _kSessionLock = 'agricore_session_lock_enabled';

  static Future<bool> isBiometricQuickUnlockEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kBiometricUnlock) ?? false;
  }

  static Future<void> setBiometricQuickUnlock(bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kBiometricUnlock, value);
  }

  static Future<bool> isSessionLockEnabled() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_kSessionLock) ?? false;
  }

  static Future<void> setSessionLock(bool value) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kSessionLock, value);
  }
}
