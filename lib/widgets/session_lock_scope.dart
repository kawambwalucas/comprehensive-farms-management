import 'package:flutter/material.dart';

import '../services/biometric_service.dart';
import '../services/session_lock_prefs.dart';

/// When enabled, requires biometric unlock after cold start and when returning from background.
class SessionLockScope extends StatefulWidget {
  const SessionLockScope({super.key, required this.child});

  final Widget child;

  @override
  State<SessionLockScope> createState() => _SessionLockScopeState();
}

class _SessionLockScopeState extends State<SessionLockScope> with WidgetsBindingObserver {
  bool _locked = false;
  bool _sessionLockEnabled = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _load() async {
    final enabled = await SessionLockPrefs.isSessionLockEnabled();
    final bioOk = await BiometricService.isAvailable();
    if (!mounted) return;
    setState(() {
      _sessionLockEnabled = enabled && bioOk;
      _locked = enabled && bioOk;
      _checking = false;
    });
    if (_locked) {
      _tryUnlock();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _sessionLockEnabled) {
      setState(() => _locked = true);
      _tryUnlock();
    }
  }

  Future<void> _tryUnlock() async {
    final ok = await BiometricService.authenticate(
      localizedReason: 'Unlock Agricore to view your farm data',
    );
    if (!mounted) return;
    if (ok) {
      setState(() => _locked = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Stack(
      children: [
        widget.child,
        if (_locked)
          Positioned.fill(
            child: ColoredBox(
              color: const Color(0xFF103D2D).withValues(alpha: 0.96),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.fingerprint, size: 72, color: Colors.white),
                      const SizedBox(height: 16),
                      Text(
                        'Session locked',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Your data stays on this device until you unlock. Works offline with cached records.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 28),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton.icon(
                          onPressed: _tryUnlock,
                          icon: const Icon(Icons.fingerprint),
                          label: const Text('Unlock with biometrics'),
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFE7A545),
                            foregroundColor: const Color(0xFF142019),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
