import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

class LivestockService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'livestock';

  /// Get all livestock for a farm
  static Future<List<Map<String, dynamic>>> getLivestockByFarm(String farmId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection(_collection)
          .where('farm_id', isEqualTo: farmId)
          .get();
      
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      developer.log('Error fetching livestock', error: e, name: 'LivestockService');
      return [];
    }
  }

  /// Create a new livestock entry
  static Future<Map<String, dynamic>> createLivestock({
    required String farmId,
    required String animalType,
    required String breed,
    required int count,
    String? status,
    String? notes,
  }) async {
    try {
      DocumentReference docRef = await _db.collection(_collection).add({
        'farm_id': farmId,
        'animal_type': animalType,
        'breed': breed,
        'count': count,
        'status': status ?? 'Healthy',
        'notes': notes ?? '',
        'created_at': FieldValue.serverTimestamp(),
        'user_id': AuthService.currentUser?.uid,
      });

      return {'success': true, 'id': docRef.id};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Update livestock info
  static Future<Map<String, dynamic>> updateLivestock(String id, Map<String, dynamic> updates) async {
    try {
      await _db.collection(_collection).doc(id).update({
        ...updates,
        'updated_at': FieldValue.serverTimestamp(),
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Delete livestock
  static Future<Map<String, dynamic>> deleteLivestock(String id) async {
    try {
      await _db.collection(_collection).doc(id).delete();
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
