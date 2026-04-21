import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

/// Inventory Service - Handles inventory management API operations using Firestore
class InventoryService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'inventory';

  /// Get all inventory items for a farm
  static Future<Map<String, dynamic>> getInventoryByFarm(String farmId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection(_collection)
          .where('farm_id', isEqualTo: farmId)
          .get();
      
      final items = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      return {'success': true, 'data': items};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Get inventory item by ID
  static Future<Map<String, dynamic>> getInventoryById(String inventoryId) async {
    try {
      DocumentSnapshot doc = await _db.collection(_collection).doc(inventoryId).get();
      if (doc.exists) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return {'success': true, 'data': data};
      }
      return {'success': false, 'message': 'Item not found'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Create new inventory item
  static Future<Map<String, dynamic>> createInventoryItem({
    required String farmId,
    required String itemName,
    required String categoryId,
    required int quantity,
    required String unit,
    String? location,
    double? unitCost,
    String? notes,
  }) async {
    try {
      DocumentReference docRef = await _db.collection(_collection).add({
        'farm_id': farmId,
        'item_name': itemName,
        'category_id': categoryId,
        'quantity': quantity,
        'unit': unit,
        'location': location ?? '',
        'unit_cost': unitCost ?? 0,
        'notes': notes ?? '',
        'created_at': FieldValue.serverTimestamp(),
        'user_id': AuthService.currentUser?.uid,
      });

      return {'success': true, 'id': docRef.id};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Update inventory item
  static Future<Map<String, dynamic>> updateInventoryItem({
    required String inventoryId,
    Map<String, dynamic>? updates,
  }) async {
    try {
      await _db.collection(_collection).doc(inventoryId).update({
        ...?updates,
        'updated_at': FieldValue.serverTimestamp(),
      });
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Delete inventory item
  static Future<Map<String, dynamic>> deleteInventoryItem(String inventoryId) async {
    try {
      await _db.collection(_collection).doc(inventoryId).delete();
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Record inventory transaction (usage, addition, adjustment)
  static Future<Map<String, dynamic>> recordTransaction({
    required String inventoryId,
    required String transactionType, // 'usage', 'addition', 'adjustment'
    required int quantity,
    String? reason,
    String? notes,
  }) async {
    try {
      // 1. Log the transaction
      await _db.collection('inventory_transactions').add({
        'inventory_id': inventoryId,
        'transaction_type': transactionType,
        'quantity': quantity,
        'reason': reason ?? '',
        'notes': notes ?? '',
        'transaction_date': FieldValue.serverTimestamp(),
        'user_id': AuthService.currentUser?.uid,
      });

      // 2. Update the actual inventory quantity
      DocumentReference itemRef = _db.collection(_collection).doc(inventoryId);
      await _db.runTransaction((transaction) async {
        DocumentSnapshot snapshot = await transaction.get(itemRef);
        if (!snapshot.exists) throw Exception("Item does not exist!");

        int currentQty = (snapshot.data() as Map<String, dynamic>)['quantity'] ?? 0;
        int newQty = currentQty;

        if (transactionType == 'usage') {
          newQty -= quantity;
        } else if (transactionType == 'addition') {
          newQty += quantity;
        } else {
          newQty = quantity; // adjustment
        }

        transaction.update(itemRef, {'quantity': newQty});
      });

      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Get inventory transactions
  static Future<Map<String, dynamic>> getTransactions(String inventoryId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection('inventory_transactions')
          .where('inventory_id', isEqualTo: inventoryId)
          .orderBy('transaction_date', descending: true)
          .get();
      
      final txs = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      return {'success': true, 'data': txs};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
