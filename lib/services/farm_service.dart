import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

class FarmService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'farms';

  /// Get all farms for the current logged-in user
  static Future<List<Map<String, dynamic>>> getAllFarms() async {
    final user = AuthService.currentUser;
    if (user == null) return [];

    try {
      QuerySnapshot snapshot = await _db
          .collection(_collection)
          .where('user_id', isEqualTo: user.uid)
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      developer.log('Error fetching farms', error: e, name: 'FarmService');
      return [];
    }
  }

  /// Get farm summary (Added for backup and dashboard consistency)
  static Future<Map<String, dynamic>> getFarmSummary(String farmId) async {
    try {
      DocumentSnapshot farmDoc = await _db.collection(_collection).doc(farmId).get();
      if (!farmDoc.exists) return {'success': false, 'message': 'Farm not found'};

      // Aggregate data for summary
      final crops = await _db.collection('crops').where('farm_id', isEqualTo: farmId).get();
      final livestock = await _db.collection('livestock').where('farm_id', isEqualTo: farmId).get();
      final activities = await _db.collection('activities').where('farm_id', isEqualTo: farmId).get();

      return {
        'success': true,
        'data': {
          'farm': farmDoc.data(),
          'crop_count': crops.docs.length,
          'livestock_count': livestock.docs.length,
          'activity_count': activities.docs.length,
        }
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Get farm by ID
  static Future<Map<String, dynamic>?> getFarmById(String farmId) async {
    try {
      DocumentSnapshot doc = await _db.collection(_collection).doc(farmId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }
      return null;
    } catch (e) {
      developer.log('Error fetching farm', error: e, name: 'FarmService');
      return null;
    }
  }

  /// Create a new farm
  static Future<Map<String, dynamic>> createFarm({
    required String farmName,
    required String location,
    String? description,
    double? totalArea,
  }) async {
    final user = AuthService.currentUser;
    if (user == null) return {'success': false, 'message': 'User not logged in'};

    try {
      DocumentReference docRef = await _db.collection(_collection).add({
        'user_id': user.uid,
        'farm_name': farmName,
        'location': location,
        'description': description ?? '',
        'total_area': totalArea ?? 0,
        'created_at': FieldValue.serverTimestamp(),
      });

      // Update user document with this farm_id as the default
      await _db.collection('users').doc(user.uid).update({
        'farm_id': docRef.id,
      });

      return {'success': true, 'id': docRef.id};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Update farm details
  static Future<Map<String, dynamic>> updateFarm({
    required String farmId,
    Map<String, dynamic>? updates,
  }) async {
    try {
      await _db.collection(_collection).doc(farmId).update({
        ...?updates,
        'updated_at': FieldValue.serverTimestamp(),
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Delete a farm
  static Future<Map<String, dynamic>> deleteFarm(String farmId) async {
    try {
      await _db.collection(_collection).doc(farmId).delete();
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
