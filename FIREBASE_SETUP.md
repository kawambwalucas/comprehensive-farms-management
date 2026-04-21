# Firebase Setup (Android + Web)

## 1. Create Firebase apps
- In Firebase Console, open project `farm-project-app`.
- Add Android app with package name: `com.agricore.app`.
- Add Web app for this project.

## 2. Download platform files
- Android: place `google-services.json` at `android/app/google-services.json`.
- iOS (when needed): place `GoogleService-Info.plist` at `ios/Runner/GoogleService-Info.plist`.

## 3. Set app IDs used by Flutter
You can set app IDs without editing source:

```powershell
flutter run --dart-define=FIREBASE_ANDROID_APP_ID=1:XXX:android:XXX
```

For web:

```powershell
flutter run -d chrome --dart-define=FIREBASE_WEB_APP_ID=1:XXX:web:XXX
```

Or put the real IDs directly in `lib/firebase_options.dart`.

## 4. Optional: use FlutterFire CLI (recommended)
Install:

```powershell
dart pub global activate flutterfire_cli
```

Configure (from project root):

```powershell
flutterfire configure --project=farm-project-app --android-package-name=com.agricore.app --platforms=android,web
```

This regenerates `lib/firebase_options.dart` with correct values.

## 5. Verify

```powershell
flutter clean
flutter pub get
flutter run
```

If startup logs `Firebase Ready`, connection is active.
