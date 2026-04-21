import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError('iOS not configured yet.');
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
        return web;
      default:
        throw UnsupportedError('DefaultFirebaseOptions are not supported for this platform.');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAeZu-icCQWFUFPmNVNRGIjfgy8uG8iO6U',
    appId: '1:914770714155:web:3bf713c18bd19173c6546e',
    messagingSenderId: '914770714155',
    projectId: 'farm-project-app',
    authDomain: 'farm-project-app.firebaseapp.com',
    storageBucket: 'farm-project-app.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyB1diuxGElx6TGmOfLYGb23EisC9u5T3O8',
    appId: '1:952473568362:android:eba77d1ab348dfcac6b613',
    messagingSenderId: '952473568362',
    projectId: 'farm-project-app',
    storageBucket: 'farm-project-app.firebasestorage.app',
  );
}
