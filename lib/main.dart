import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'app/app_root.dart';
import 'app/email_link_auth_listener.dart';
import 'firebase_options.dart';
import 'providers/language_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/profile_screen.dart';
import 'services/auth_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const AgriCoreApp());
}

class AgriCoreApp extends StatelessWidget {
  const AgriCoreApp({super.key});

  static Future<void> _initializeServices() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    AuthService.configureFirestoreOfflineFirst();
  }

  @override
  Widget build(BuildContext context) {
    const seed = Color(0xFF1F7A5A);
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => LanguageProvider()..loadLanguagePreference(),
        ),
        ChangeNotifierProvider(
          create: (_) => ThemeProvider()..loadThemePreference(),
        ),
      ],
      child: MaterialApp(
        title: 'Agricore',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: seed,
            primary: const Color(0xFF1F7A5A),
            secondary: const Color(0xFFE7A545),
            surface: const Color(0xFFF8F7F2),
          ),
          scaffoldBackgroundColor: const Color(0xFFF8F7F2),
          useMaterial3: true,
          fontFamily: 'Georgia',
          appBarTheme: const AppBarTheme(
            centerTitle: false,
            backgroundColor: Colors.transparent,
            foregroundColor: Color(0xFF1C2A22),
            elevation: 0,
          ),
          cardTheme: CardThemeData(
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            color: Colors.white,
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFF1F7A5A), width: 1.5),
            ),
          ),
        ),
        home: FutureBuilder<void>(
          future: _initializeServices(),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const _StartupScaffold(
                child: CircularProgressIndicator(),
              );
            }

            if (snapshot.hasError) {
              final error = snapshot.error?.toString() ?? 'Unknown startup error';
              return _StartupScaffold(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off, size: 56, color: Colors.redAccent),
                      const SizedBox(height: 16),
                      const Text(
                        'Firebase setup failed',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        error,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Color(0xFF5A6A60), height: 1.35),
                      ),
                    ],
                  ),
                ),
              );
            }

            return const EmailLinkAuthListener(child: AppRoot());
          },
        ),
        routes: {
          '/signup': (context) => const SignUpScreen(),
          '/profile': (context) => const ProfileScreen(),
        },
      ),
    );
  }
}

class _StartupScaffold extends StatelessWidget {
  const _StartupScaffold({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F2),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: child,
        ),
      ),
    );
  }
}
