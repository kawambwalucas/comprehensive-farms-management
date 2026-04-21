import 'package:shared_preferences/shared_preferences.dart';

/// Firebase requires the same email used to request the link when completing sign-in.
class EmailLinkPrefs {
  static const _kPendingEmail = 'agricore_email_link_pending_email';

  static Future<void> savePendingEmail(String email) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kPendingEmail, email.trim().toLowerCase());
  }

  static Future<String?> readPendingEmail() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kPendingEmail);
  }

  static Future<void> clearPendingEmail() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kPendingEmail);
  }
}
