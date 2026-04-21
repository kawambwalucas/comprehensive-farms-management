import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

class ActivityService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'activities';

  /// Get all activities for a farm
  static Future<Map<String, dynamic>> getActivitiesByFarm(String farmId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection(_collection)
          .where('farm_id', isEqualTo: farmId)
          .orderBy('activity_date', descending: true)
          .get();
      
      final activities = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      return {'success': true, 'data': activities};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Create a new activity
  static Future<Map<String, dynamic>> createActivity({
    required String farmId,
    required String activityName,
    required String activityDate,
    required String activityType, // Added required parameter
    String? status,
    String? description,
    String? cost,
    String? priority, // Added parameter
  }) async {
    try {
      DocumentReference docRef = await _db.collection(_collection).add({
        'farm_id': farmId,
        'activity_name': activityName,
        'activity_type': activityType,
        'activity_date': activityDate,
        'status': status ?? 'Pending',
        'description': description ?? '',
        'cost': cost ?? '0',
        'priority': priority ?? 'Medium',
        'created_at': FieldValue.serverTimestamp(),
        'user_id': AuthService.currentUser?.uid,
      });

      return {'success': true, 'id': docRef.id};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Update an activity
  static Future<Map<String, dynamic>> updateActivity({
    required String activityId,
    String? status,
    Map<String, dynamic>? updates,
  }) async {
    try {
      final finalUpdates = updates ?? {};
      if (status != null) finalUpdates['status'] = status;

      await _db.collection(_collection).doc(activityId).update({
        ...finalUpdates,
        'updated_at': FieldValue.serverTimestamp(),
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Delete an activity
  static Future<Map<String, dynamic>> deleteActivity(String id) async {
    try {
      await _db.collection(_collection).doc(id).delete();
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
