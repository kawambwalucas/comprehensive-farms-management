import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/firebase_email_link_config.dart';
import 'email_link_prefs.dart';
import 'last_login_prefs.dart';

class AuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static String? _pendingVerificationId;

  static String? get pendingVerificationId => _pendingVerificationId;

  /// Firestore reads/writes queue offline and sync when connectivity returns.
  static void configureFirestoreOfflineFirst() {
    _firestore.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  static Future<bool> isAuthenticated() async {
    return _auth.currentUser != null;
  }

  static User? get currentUser => _auth.currentUser;

  static Future<Map<String, dynamic>?> getUserInfo() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  static Future<Map<String, dynamic>> login({
    required String emailOrPhone,
    required String password,
  }) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: emailOrPhone.trim(),
        password: password.trim(),
      );

      await _ensureUserDocFromAuth(result.user);
      final email = result.user?.email;
      if (email != null && email.isNotEmpty) {
        await LastLoginPrefs.saveEmail(email);
      }

      return {
        'success': true,
        'user': result.user,
        'message': 'Login successful',
      };
    } on FirebaseAuthException catch (e) {
      String message = 'Login failed';
      if (e.code == 'user-not-found') {
        message = 'No user found for that email.';
      } else if (e.code == 'wrong-password') {
        message = 'Wrong password provided.';
      } else if (e.code == 'invalid-email') {
        message = 'The email address is badly formatted.';
      } else {
        message = e.message ?? message;
      }

      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
    String? fullName,
    String? phone,
    String? phoneNumber,
  }) async {
    final trimmedEmail = email.trim();
    final trimmedPassword = password.trim();
    final trimmedFullName = fullName?.trim() ?? '';
    final trimmedPhone = (phone ?? phoneNumber ?? '').trim();

    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: trimmedPassword,
      );

      final user = result.user;
      if (user == null) {
        return {'success': false, 'message': 'Account created, but no user session was returned.'};
      }

      if (trimmedFullName.isNotEmpty && user.displayName != trimmedFullName) {
        await user.updateDisplayName(trimmedFullName);
      }

      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'email': trimmedEmail,
        'full_name': trimmedFullName.isEmpty ? null : trimmedFullName,
        'phone': trimmedPhone.isEmpty ? null : trimmedPhone,
        'role': 'user',
        'onboarding_completed': false,
        'setup_progress': 0,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _ensureUserDocFromAuth(_auth.currentUser);
      await LastLoginPrefs.saveEmail(trimmedEmail);

      return {
        'success': true,
        'user': _auth.currentUser,
        'message': 'Account created successfully',
      };
    } on FirebaseAuthException catch (e) {
      String message = 'Sign up failed';
      switch (e.code) {
        case 'email-already-in-use':
          message = 'That email address is already in use.';
          break;
        case 'invalid-email':
          message = 'The email address is badly formatted.';
          break;
        case 'weak-password':
          message = 'Choose a stronger password with at least 6 characters.';
          break;
        case 'operation-not-allowed':
          message = 'Email/password sign-in is not enabled in Firebase Authentication.';
          break;
        default:
          message = e.message ?? message;
      }
      return {'success': false, 'message': message};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      final googleSignIn = GoogleSignIn();
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        return {'success': false, 'message': 'Sign in cancelled'};
      }

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final result = await _auth.signInWithCredential(credential);
      await _ensureUserDocFromAuth(result.user);
      final email = result.user?.email;
      if (email != null && email.isNotEmpty) {
        await LastLoginPrefs.saveEmail(email);
      }

      return {'success': true, 'message': 'Signed in with Google'};
    } catch (e) {
      return {
        'success': false,
        'message':
            'Google sign-in failed. Add an OAuth client in Firebase Console and try again. ($e)',
      };
    }
  }

  /// SMS OTP — returns when the verification code is sent (or auto-sign-in completes).
  static Future<Map<String, dynamic>> startPhoneVerification(String rawPhone) async {
    final phone = rawPhone.trim();
    if (phone.isEmpty) {
      return {'success': false, 'message': 'Enter a phone number with country code (e.g. +260...)'};
    }

    final completer = Completer<Map<String, dynamic>>();

    _auth
        .verifyPhoneNumber(
      phoneNumber: phone,
      timeout: const Duration(seconds: 90),
      verificationCompleted: (PhoneAuthCredential credential) async {
        final result = await _auth.signInWithCredential(credential);
        await _ensureUserDocFromAuth(result.user);
        if (!completer.isCompleted) {
          completer.complete({
            'success': true,
            'message': 'Signed in automatically',
            'auto': true,
          });
        }
      },
      verificationFailed: (FirebaseAuthException e) {
        if (!completer.isCompleted) {
          completer.complete({
            'success': false,
            'message': e.message ?? 'Phone verification failed',
          });
        }
      },
      codeSent: (String verificationId, int? resendToken) {
        _pendingVerificationId = verificationId;
        if (!completer.isCompleted) {
          completer.complete({'success': true, 'message': 'Verification code sent'});
        }
      },
      codeAutoRetrievalTimeout: (String verificationId) {
        _pendingVerificationId = verificationId;
      },
    )
        .catchError((Object e) {
      if (!completer.isCompleted) {
        completer.complete({'success': false, 'message': e.toString()});
      }
    });

    return completer.future.timeout(
      const Duration(seconds: 95),
      onTimeout: () => {
        'success': false,
        'message': 'Verification timed out. Try again.',
      },
    );
  }

  static Future<Map<String, dynamic>> submitPhoneSmsCode(String smsCode) async {
    final vid = _pendingVerificationId;
    if (vid == null) {
      return {'success': false, 'message': 'Request a code first.'};
    }
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: vid,
        smsCode: smsCode.trim(),
      );
      final result = await _auth.signInWithCredential(credential);
      await _ensureUserDocFromAuth(result.user);
      _pendingVerificationId = null;
      return {'success': true, 'message': 'Signed in with phone'};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': e.message ?? 'Invalid code'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Passwordless sign-in: sends an email with a link. Enable "Email link" in Firebase Console → Authentication → Email.
  static Future<Map<String, dynamic>> sendEmailSignInLink(String rawEmail) async {
    final email = rawEmail.trim();
    if (email.isEmpty) {
      return {'success': false, 'message': 'Enter your email address'};
    }
    try {
      await EmailLinkPrefs.savePendingEmail(email);
      await _auth.sendSignInLinkToEmail(
        email: email,
        actionCodeSettings: ActionCodeSettings(
          url: FirebaseEmailLinkConfig.actionContinueUrl,
          handleCodeInApp: true,
          androidPackageName: FirebaseEmailLinkConfig.androidPackageName,
          androidMinimumVersion: '1',
          iOSBundleId: FirebaseEmailLinkConfig.iosBundleId,
        ),
      );
      return {
        'success': true,
        'message': 'Check your email for the sign-in link. Open it on this device.',
      };
    } on FirebaseAuthException catch (e) {
      return {
        'success': false,
        'message': e.message ?? 'Could not send sign-in email. Enable Email link in Firebase Console.',
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Call when the app opens with [emailLink] from the sign-in email (same device as [EmailLinkPrefs]).
  static Future<Map<String, dynamic>> completeSignInWithEmailLink({
    required String emailLink,
  }) async {
    final email = await EmailLinkPrefs.readPendingEmail();
    if (email == null || email.isEmpty) {
      return {
        'success': false,
        'message':
            'Missing saved email. Request a new link from the login screen and open it on this phone.',
      };
    }
    try {
      final result = await _auth.signInWithEmailLink(email: email, emailLink: emailLink);
      await _ensureUserDocFromAuth(result.user);
      await EmailLinkPrefs.clearPendingEmail();
      await LastLoginPrefs.saveEmail(email);
      return {'success': true, 'message': 'Signed in with email link'};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': e.message ?? 'Email link sign-in failed'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<Map<String, dynamic>> sendPasswordResetEmail(String email) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) {
      return {'success': false, 'message': 'Enter your email address'};
    }
    try {
      await _auth.sendPasswordResetEmail(email: trimmed);
      return {'success': true, 'message': 'Password reset email sent'};
    } on FirebaseAuthException catch (e) {
      return {'success': false, 'message': e.message ?? 'Could not send reset email'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  static Future<void> _ensureUserDocFromAuth(User? user) async {
    if (user == null) return;
    final ref = _firestore.collection('users').doc(user.uid);
    final snap = await ref.get();

    final common = <String, dynamic>{
      'uid': user.uid,
      'email': user.email,
      'role': 'user',
      'updated_at': FieldValue.serverTimestamp(),
    };
    if (user.displayName != null && user.displayName!.isNotEmpty) {
      common['full_name'] = user.displayName;
    }
    if (user.phoneNumber != null && user.phoneNumber!.isNotEmpty) {
      common['phone'] = user.phoneNumber;
    }
    if (user.photoURL != null && user.photoURL!.isNotEmpty) {
      common['photo_url'] = user.photoURL;
    }

    if (!snap.exists) {
      await ref.set({
        ...common,
        'onboarding_completed': false,
        'setup_progress': 0,
        'created_at': FieldValue.serverTimestamp(),
      });
    } else {
      await ref.set(common, SetOptions(merge: true));
    }
  }

  static Future<void> completeOnboarding() async {
    final user = _auth.currentUser;
    if (user == null) return;
    await _firestore.collection('users').doc(user.uid).set(
      {
        'onboarding_completed': true,
        'setup_progress': 100,
        'farm_ready_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  static Future<void> updateSetupProgress(int percent) async {
    final user = _auth.currentUser;
    if (user == null) return;
    final clamped = percent.clamp(0, 100);
    await _firestore.collection('users').doc(user.uid).set(
      {
        'setup_progress': clamped,
        'updated_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  static Future<void> logout() async {
    _pendingVerificationId = null;
    await EmailLinkPrefs.clearPendingEmail();
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await _auth.signOut();
  }
}
