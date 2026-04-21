import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';

/// Completes passwordless email-link sign-in when the user opens the link on this device.
class EmailLinkAuthListener extends StatefulWidget {
  const EmailLinkAuthListener({super.key, required this.child});

  final Widget child;

  @override
  State<EmailLinkAuthListener> createState() => _EmailLinkAuthListenerState();
}

class _EmailLinkAuthListenerState extends State<EmailLinkAuthListener> {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _sub;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _listen();
    if (kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final u = Uri.base;
        if (u.hasFragment || u.hasQuery) {
          _handleUri(u);
        }
      });
    }
  }

  Future<void> _listen() async {
    if (kIsWeb) {
      return;
    }
    try {
      final initial = await _appLinks.getInitialLink();
      if (initial != null) {
        await _handleUri(initial);
      }
    } catch (e) {
      debugPrint('Email link initial link: $e');
    }

    _sub = _appLinks.uriLinkStream.listen(
      _handleUri,
      onError: (Object e) => debugPrint('Email link stream: $e'),
    );
  }

  Future<void> _handleUri(Uri? uri) async {
    if (uri == null || _busy) return;
    final link = uri.toString();
    if (!FirebaseAuth.instance.isSignInWithEmailLink(link)) {
      return;
    }
    if (FirebaseAuth.instance.currentUser != null) {
      return;
    }

    setState(() => _busy = true);
    try {
      final result = await AuthService.completeSignInWithEmailLink(emailLink: link);
      if (!mounted) return;
      if (result['success'] != true) {
        final msg = result['message']?.toString() ?? 'Email link sign-in failed';
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_busy)
          const Positioned.fill(
            child: IgnorePointer(
              child: ColoredBox(
                color: Color(0x22000000),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
          ),
      ],
    );
  }
}
