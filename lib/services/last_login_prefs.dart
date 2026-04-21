import 'package:shared_preferences/shared_preferences.dart';

class LastLoginPrefs {
  static const _kEmail = 'agricore_last_login_email';

  static Future<void> saveEmail(String email) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kEmail, email.trim());
  }

  static Future<String?> readEmail() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kEmail);
  }
}
