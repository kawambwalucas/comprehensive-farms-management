import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../screens/auth/login_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../services/auth_service.dart';
import '../widgets/offline_status_banner.dart';
import '../widgets/session_lock_scope.dart';

/// Routes signed-out users to the welcome/login flow, new users to onboarding, everyone else to the dashboard.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

bool _isOnboardingDone(Map<String, dynamic> info) {
  final v = info['onboarding_completed'];
  if (v == true) return true;
  if (v == false) return false;
  return true;
}

class _AppRootState extends State<AppRoot> {
  int _epoch = 0;

  void _onOnboardingComplete() {
    setState(() => _epoch++);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnap) {
        if (authSnap.connectionState == ConnectionState.waiting) {
          return const _SplashScaffold();
        }

        final user = authSnap.data;
        if (user == null) {
          return const LoginScreen();
        }

        return FutureBuilder<Map<String, dynamic>?>(
          key: ValueKey('${user.uid}_$_epoch'),
          future: AuthService.getUserInfo(),
          builder: (context, infoSnap) {
            if (infoSnap.connectionState != ConnectionState.done) {
              return const _SplashScaffold();
            }

            final info = infoSnap.data ?? {};
            final done = _isOnboardingDone(info);

            if (!done) {
              return OnboardingScreen(onComplete: _onOnboardingComplete);
            }

            return OfflineStatusBanner(
              child: SessionLockScope(
                child: const DashboardScreen(),
              ),
            );
          },
        );
      },
    );
  }
}

class _SplashScaffold extends StatelessWidget {
  const _SplashScaffold();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.agriculture, size: 56, color: Color(0xFF1F7A5A)),
            SizedBox(height: 16),
            CircularProgressIndicator(),
          ],
        ),
      ),
    );
  }
}
