import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

class LaborRecordService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'labor_records';

  /// Get all labor records for a farm
  static Future<Map<String, dynamic>> getLaborRecordsByFarm(String farmId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection(_collection)
          .where('farm_id', isEqualTo: farmId)
          .orderBy('work_date', descending: true)
          .get();
      
      final records = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      return {'success': true, 'data': records};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Create new labor record
  static Future<Map<String, dynamic>> createLaborRecord({
    required String farmId,
    required String workerName,
    required String workDate,
    required double hoursWorked,
    String? workType,
    String? description,
    double? hourlyRate,
    double? totalCost,
  }) async {
    try {
      DocumentReference docRef = await _db.collection(_collection).add({
        'farm_id': farmId,
        'worker_name': workerName,
        'work_date': workDate,
        'hours_worked': hoursWorked,
        'work_type': workType ?? 'General',
        'description': description ?? '',
        'hourly_rate': hourlyRate ?? 0,
        'total_cost': totalCost ?? (hoursWorked * (hourlyRate ?? 0)),
        'created_at': FieldValue.serverTimestamp(),
        'user_id': AuthService.currentUser?.uid,
      });

      return {'success': true, 'id': docRef.id};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Update labor record
  static Future<Map<String, dynamic>> updateLaborRecord({
    required String recordId,
    Map<String, dynamic>? updates,
  }) async {
    try {
      await _db.collection(_collection).doc(recordId).update({
        ...?updates,
        'updated_at': FieldValue.serverTimestamp(),
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Delete labor record
  static Future<Map<String, dynamic>> deleteLaborRecord(String recordId) async {
    try {
      await _db.collection(_collection).doc(recordId).delete();
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Get labor statistics for a farm (Simplified Firestore version)
  static Future<Map<String, dynamic>> getStatistics({required String farmId}) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection(_collection)
          .where('farm_id', isEqualTo: farmId)
          .get();
      
      double totalHours = 0;
      double totalCost = 0;
      int workerCount = snapshot.docs.length;

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        totalHours += (data['hours_worked'] ?? 0).toDouble();
        totalCost += (data['total_cost'] ?? 0).toDouble();
      }

      return {
        'success': true,
        'data': {
          'total_hours': totalHours,
          'total_cost': totalCost,
          'worker_records': workerCount,
        }
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
