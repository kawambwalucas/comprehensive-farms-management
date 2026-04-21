import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

class ProfileService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Update user profile in Firestore
  static Future<void> updateProfile(Map<String, dynamic> updateData) async {
    final user = AuthService.currentUser;
    if (user == null) throw Exception('User not found');

    try {
      await _firestore.collection('users').doc(user.uid).update({
        ...updateData,
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  /// Change user password (Firebase Auth handles this)
  static Future<void> changePassword(String newPassword) async {
    final user = AuthService.currentUser;
    if (user == null) throw Exception('User not found');

    try {
      await user.updatePassword(newPassword);
    } catch (e) {
      throw Exception('Failed to change password: $e');
    }
  }

  /// Get additional user info from Firestore
  static Future<Map<String, dynamic>?> getProfileData() async {
    final user = AuthService.currentUser;
    if (user == null) return null;

    try {
      DocumentSnapshot doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        return doc.data() as Map<String, dynamic>;
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}
