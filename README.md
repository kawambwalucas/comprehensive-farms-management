# Farm Manager Pro

A comprehensive Flutter-based mobile application for farm management, designed to run on Android Studio.

## Features

- **Dashboard**: Overview of farm statistics, alerts, and upcoming tasks
- **Crop Management**: Track crops, planting dates, areas, and health status
- **Livestock Management**: Monitor livestock counts, health, and checkup schedules
- **Irrigation Management**: Manage water usage and irrigation schedules
- **Inventory Management**: Track farm supplies and inventory levels
- **Financial Overview**: Monitor revenue, expenses, and transactions

## Prerequisites

Before running this app, ensure you have:

1. **Flutter SDK** (3.9.2 or higher)
   - Download from [flutter.dev](https://flutter.dev/docs/get-started/install)
   - Verify installation: `flutter doctor`

2. **Android Studio**
   - Download from [developer.android.com/studio](https://developer.android.com/studio)
   - Install Android SDK and required tools through Android Studio

3. **Android Emulator or Physical Device**
   - Set up an Android Virtual Device (AVD) in Android Studio, or
   - Enable USB debugging on a physical Android device

## Setup Instructions

### 1. Clone or Open the Project

Open the project folder in Android Studio:
- File → Open → Select the project directory

### 2. Install Dependencies

Run the following command in the terminal (or use Android Studio's terminal):

```bash
flutter pub get
```

### 3. Verify Flutter Setup

```bash
flutter doctor
```

Ensure all checks pass, especially:
- Flutter (Channel stable)
- Android toolchain
- Android Studio

### 4. Run the App

**Option A: Using Android Studio**
1. Open the project in Android Studio
2. Wait for Gradle sync to complete
3. Select an Android device/emulator from the device dropdown
4. Click the "Run" button (green play icon) or press `Shift + F10`

**Option B: Using Command Line**
```bash
flutter run
```

### 5. Build APK (Optional)

To build a release APK:

```bash
flutter build apk --release
```

The APK will be located at: `build/app/outputs/flutter-apk/app-release.apk`

## Project Structure

```
comprehensive_farm_management_app/
├── android/          # Android-specific files and configurations
├── ios/              # iOS-specific files (for future iOS support)
├── lib/
│   └── main.dart     # Main Flutter application code
├── pubspec.yaml      # Flutter dependencies and project configuration
└── README.md         # This file
```

## Android Configuration

The Android project is configured with:
- **Min SDK**: Automatically set by Flutter
- **Target SDK**: Latest stable Android version
- **Kotlin**: Used for Android native code
- **Gradle**: Build system configured for Flutter

## Troubleshooting

### Gradle Sync Issues
- Ensure `local.properties` contains the correct Flutter SDK path
- Try: `flutter clean` then `flutter pub get`

### Build Errors
- Run `flutter doctor` to check for issues
- Ensure Android SDK and build tools are properly installed
- Try invalidating caches: File → Invalidate Caches / Restart

### Emulator Not Starting
- Ensure Android Virtual Device (AVD) is properly configured
- Check that hardware acceleration is enabled

## Development

This app is built with:
- **Flutter**: Cross-platform UI framework
- **Dart**: Programming language
- **Material Design**: UI components and theming

## License

This project is a Flutter application template for farm management.
