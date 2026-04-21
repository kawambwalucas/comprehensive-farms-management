import '../firebase_options.dart';

/// Continue URL for [ActionCodeSettings] — must be on an [authorized domain](https://console.firebase.google.com) for your project.
class FirebaseEmailLinkConfig {
  static String get projectId => DefaultFirebaseOptions.android.projectId;

  /// Hosted auth handler path used with email link sign-in.
  static String get actionContinueUrl => 'https://$projectId.firebaseapp.com/__/auth/links';

  static const String androidPackageName = 'com.agricore.app';
  static const String iosBundleId = 'com.agricore.app';
}
