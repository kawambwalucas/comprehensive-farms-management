import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

class CropProductionService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'crops';

  /// Get all crops for a farm
  static Future<List<Map<String, dynamic>>> getCropsByFarm(String farmId) async {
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
      developer.log('Error fetching crops', error: e, name: 'CropProductionService');
      return [];
    }
  }

  /// Create a new crop entry
  static Future<Map<String, dynamic>> createCrop({
    required String farmId,
    required String cropName,
    required String variety,
    required double areaPlanted,
    required String plantedDate,
    String? expectedHarvestDate,
    String? status,
    String? notes,
  }) async {
    try {
      DocumentReference docRef = await _db.collection(_collection).add({
        'farm_id': farmId,
        'crop_name': cropName,
        'variety': variety,
        'area_planted': areaPlanted,
        'planted_date': plantedDate,
        'expected_harvest_date': expectedHarvestDate,
        'status': status ?? 'Active',
        'notes': notes ?? '',
        'created_at': FieldValue.serverTimestamp(),
        'user_id': AuthService.currentUser?.uid,
      });

      return {'success': true, 'id': docRef.id};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Update crop information
  static Future<Map<String, dynamic>> updateCrop({
    required String cropId,
    Map<String, dynamic>? updates,
  }) async {
    try {
      await _db.collection(_collection).doc(cropId).update({
        ...?updates,
        'updated_at': FieldValue.serverTimestamp(),
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Delete a crop entry
  static Future<Map<String, dynamic>> deleteCrop(String cropId) async {
    try {
      await _db.collection(_collection).doc(cropId).delete();
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
