import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../providers/language_provider.dart';
import '../../services/auth_service.dart';
import '../../services/biometric_service.dart';
import '../../services/last_login_prefs.dart';
import '../../services/session_lock_prefs.dart';

enum _AuthView { welcome, email }

/// Welcome + secure email login + phone OTP + Google + voice-assisted email + accessibility-sized controls.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  _AuthView _view = _AuthView.welcome;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _speechReady = false;
  bool _listening = false;
  bool _biometricAvailable = false;

  final stt.SpeechToText _speech = stt.SpeechToText();

  @override
  void initState() {
    super.initState();
    _initSpeech();
    _checkBio();
  }

  Future<void> _initSpeech() async {
    try {
      final ok = await _speech.initialize(
        onError: (_) {},
        onStatus: (_) {},
      );
      if (mounted) setState(() => _speechReady = ok);
    } catch (_) {
      if (mounted) setState(() => _speechReady = false);
    }
  }

  Future<void> _checkBio() async {
    final v = await BiometricService.isAvailable();
    if (mounted) setState(() => _biometricAvailable = v);
  }

  @override
  void dispose() {
    _speech.stop();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loginEmail() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    final result = await AuthService.login(
      emailOrPhone: _emailController.text.trim(),
      password: _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['success'] == true) {
      await LastLoginPrefs.saveEmail(_emailController.text.trim());
      if (!mounted) return;
      await _offerBiometricUnlock();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result['message']?.toString() ?? 'Login failed'), backgroundColor: Colors.red),
    );
  }

  Future<void> _offerBiometricUnlock() async {
    if (!_biometricAvailable) return;
    final enable = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Faster unlock next time?'),
        content: const Text(
          'Enable biometric app lock so you can open Agricore with your fingerprint or face when the device has already remembered your account.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Enable')),
        ],
      ),
    );
    if (enable == true) {
      await SessionLockPrefs.setSessionLock(true);
    }
  }

  Future<void> _google() async {
    setState(() => _isLoading = true);
    final result = await AuthService.signInWithGoogle();
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (result['success'] == true) {
      await _offerBiometricUnlock();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message']?.toString() ?? 'Google sign-in failed')),
      );
    }
  }

  Future<void> _fingerprintFillEmail() async {
    if (!_biometricAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Biometrics are not available on this device.')),
      );
      return;
    }
    final ok = await BiometricService.authenticate(
      localizedReason: 'Confirm it is you to load your saved email',
    );
    if (!ok || !mounted) return;
    final saved = await LastLoginPrefs.readEmail();
    if (!mounted) return;
    if (saved != null && saved.isNotEmpty) {
      setState(() {
        _view = _AuthView.email;
        _emailController.text = saved;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your password to finish signing in.')),
      );
    } else {
      setState(() => _view = _AuthView.email);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sign in once with email, then fingerprint can recall your email.')),
      );
    }
  }

  Future<void> _toggleListen() async {
    if (!_speechReady) return;
    if (_listening) {
      await _speech.stop();
      setState(() => _listening = false);
      return;
    }
    setState(() => _listening = true);
    await _speech.listen(
      onResult: (res) {
        if (res.finalResult) {
          final text = res.recognizedWords.trim();
          if (text.contains('@')) {
            _emailController.text = text.replaceAll(' ', '');
          }
        }
      },
    );
  }

  Future<void> _sendEmailLinkFromEmailForm() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email above first')),
      );
      return;
    }
    setState(() => _isLoading = true);
    final r = await AuthService.sendEmailSignInLink(email);
    if (!mounted) return;
    setState(() => _isLoading = false);
    final success = r['success'] == true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(r['message']?.toString() ?? ''),
        backgroundColor: success ? const Color(0xFF1F7A5A) : Colors.red,
      ),
    );
  }

  Future<void> _openEmailLinkDialog() async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Passwordless sign-in'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'We will send a sign-in link to your email. Open the link on this same phone or browser — no password needed.',
                style: TextStyle(height: 1.35),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl,
                keyboardType: TextInputType.emailAddress,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'farmer.james@email.com',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Send link'),
          ),
        ],
      ),
    );
    final email = ctrl.text.trim();
    ctrl.dispose();
    if (ok != true || !mounted) return;

    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email address')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final r = await AuthService.sendEmailSignInLink(email);
    if (!mounted) return;
    setState(() => _isLoading = false);
    final success = r['success'] == true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(r['message']?.toString() ?? ''),
        backgroundColor: success ? const Color(0xFF1F7A5A) : Colors.red,
      ),
    );
  }

  void _openPhoneSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _PhoneOtpSheet(
        onBusy: (v) {
          if (mounted) setState(() => _isLoading = v);
        },
      ),
    );
  }

  Future<void> _forgotPassword() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Type your email above first, then tap Forgot password.')),
      );
      return;
    }
    final r = await AuthService.sendPasswordResetEmail(email);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(r['message']?.toString() ?? '')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();

    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF103D2D), Color(0xFF1F7A5A), Color(0xFFE7A545)],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Row(
                    children: [
                      const Spacer(),
                      PopupMenuButton<String>(
                        tooltip: 'Language',
                        icon: const Icon(Icons.language, color: Colors.white),
                        onSelected: (code) => lang.setLanguage(code),
                        itemBuilder: (_) => lang.availableLanguages
                            .map(
                              (e) => PopupMenuItem(
                                value: e['code']!,
                                child: Text(e['name']!),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: _view == _AuthView.welcome ? _buildWelcome(lang) : _buildEmailForm(lang),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_isLoading)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x33000000),
                child: Center(child: CircularProgressIndicator(color: Colors.white)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildWelcome(LanguageProvider lang) {
    return Semantics(
      label: 'Agricore welcome screen',
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: Colors.white.withValues(alpha: 0.55)),
        ),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 40,
              backgroundColor: Color(0xFF1F7A5A),
              child: Icon(Icons.agriculture, size: 44, color: Colors.white),
            ),
            const SizedBox(height: 14),
            Text(
              'Agricore',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFF142019),
                  ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Empowering Your Farm, One Record at a Time.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFF5A6A60),
                fontSize: 15,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFE9F4EE),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_done, color: Color(0xFF1F7A5A), size: 20),
                  SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Offline mode available — records cache on device and sync with Firebase when online.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF3D4F44)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _bigAction(
              icon: Icons.email_outlined,
              label: 'Sign in with Email',
              onTap: () => setState(() => _view = _AuthView.email),
            ),
            const SizedBox(height: 12),
            _bigAction(
              icon: Icons.link,
              label: 'Sign in with email link (no password)',
              onTap: _openEmailLinkDialog,
            ),
            const SizedBox(height: 12),
            _bigAction(
              icon: Icons.phone_android,
              label: 'Sign in with Phone (SMS code)',
              onTap: _openPhoneSheet,
            ),
            const SizedBox(height: 12),
            _bigAction(
              icon: Icons.g_mobiledata,
              label: 'Continue with Google',
              onTap: _google,
            ),
            if (_biometricAvailable) ...[
              const SizedBox(height: 12),
              _bigAction(
                icon: Icons.fingerprint,
                label: 'Fingerprint — load saved email',
                onTap: _fingerprintFillEmail,
                filled: true,
              ),
            ],
            const SizedBox(height: 18),
            TextButton(
              onPressed: () => Navigator.pushNamed(context, '/signup'),
              child: const Text(
                'New here? Register now',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Language: ${lang.currentLanguageName}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF8A9A90)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bigAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    if (filled) {
      return FilledButton.icon(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          backgroundColor: const Color(0xFF1F7A5A),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: _isLoading ? null : onTap,
        icon: Icon(icon, size: 26),
        label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      );
    }
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
        foregroundColor: const Color(0xFF142019),
        side: const BorderSide(color: Color(0xFFDDE4E0)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.white,
      ),
      onPressed: _isLoading ? null : onTap,
      icon: Icon(icon, size: 26),
      label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
    );
  }

  Widget _buildEmailForm(LanguageProvider lang) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => setState(() => _view = _AuthView.welcome),
                  icon: const Icon(Icons.arrow_back_ios_new),
                ),
                Expanded(
                  child: Text(
                    'Secure login',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: 'Email',
                hintText: 'farmer.james@email.com',
                prefixIcon: const Icon(Icons.email_outlined),
                suffixIcon: _speechReady
                    ? IconButton(
                        tooltip: 'Speak your email (accessibility)',
                        icon: Icon(_listening ? Icons.mic : Icons.mic_none),
                        onPressed: _toggleListen,
                      )
                    : null,
              ),
              validator: (v) {
                final value = v?.trim() ?? '';
                if (value.isEmpty) return 'Enter your email';
                if (!_emailRegex.hasMatch(value)) return 'Enter a valid email address';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: _forgotPassword, child: const Text('Forgot password?')),
            ),
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: _isLoading ? null : _sendEmailLinkFromEmailForm,
              icon: const Icon(Icons.mark_email_unread_outlined, size: 20),
              label: const Text('Send a sign-in link (no password)'),
            ),
            const SizedBox(height: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: const Color(0xFF142019),
              ),
              onPressed: _isLoading ? null : _loginEmail,
              child: const Text('Login', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
            const SizedBox(height: 10),
            if (_biometricAvailable)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  backgroundColor: const Color(0xFF1F7A5A),
                ),
                onPressed: _isLoading ? null : _fingerprintFillEmail,
                icon: const Icon(Icons.fingerprint),
                label: const Text('Use fingerprint'),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _isLoading ? null : _openPhoneSheet,
              child: const Text('Log in with SMS code instead'),
            ),
            const SizedBox(height: 12),
            const Row(
              children: [
                Icon(Icons.cloud_done, size: 18, color: Color(0xFF1F7A5A)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Offline mode available',
                    style: TextStyle(fontSize: 13, color: Color(0xFF5A6A60)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Language: ${lang.currentLanguageName}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFF8A9A90)),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhoneOtpSheet extends StatefulWidget {
  const _PhoneOtpSheet({required this.onBusy});

  final ValueChanged<bool> onBusy;

  @override
  State<_PhoneOtpSheet> createState() => _PhoneOtpSheetState();
}

class _PhoneOtpSheetState extends State<_PhoneOtpSheet> {
  final _phone = TextEditingController();
  final _sms = TextEditingController();
  bool _codeSent = false;

  @override
  void dispose() {
    _phone.dispose();
    _sms.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    widget.onBusy(true);
    final r = await AuthService.startPhoneVerification(_phone.text.trim());
    if (!mounted) return;
    widget.onBusy(false);
    final auto = r['auto'] == true;
    if (auto) {
      Navigator.of(context).pop();
      return;
    }
    if (r['success'] == true) {
      setState(() => _codeSent = true);
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(r['message']?.toString() ?? '')),
    );
  }

  Future<void> _verify() async {
    widget.onBusy(true);
    final r = await AuthService.submitPhoneSmsCode(_sms.text.trim());
    if (!mounted) return;
    widget.onBusy(false);
    if (r['success'] == true) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(r['message']?.toString() ?? 'Verification failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(left: 20, right: 20, bottom: pad + 20, top: 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'SMS login (OTP)',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Text(
            'Use your full international number (e.g. +260…). Firebase sends a one-time code.',
            style: TextStyle(color: Color(0xFF68786E)),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Phone number',
              hintText: '+260...',
              prefixIcon: Icon(Icons.phone_android),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _send,
            child: Text(_codeSent ? 'Resend code' : 'Send verification code'),
          ),
          if (_codeSent) ...[
            const SizedBox(height: 16),
            TextField(
              controller: _sms,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'SMS code',
                prefixIcon: Icon(Icons.sms_outlined),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _verify,
              child: const Text('Verify and sign in'),
            ),
          ],
        ],
      ),
    );
  }
}
