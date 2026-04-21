import 'dart:developer' as developer;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'auth_service.dart';

class FinancialService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const String _collection = 'financial_transactions';

  /// Fetch all financial transactions for a specific farm
  static Future<Map<String, dynamic>> getTransactions(String farmId) async {
    try {
      QuerySnapshot snapshot = await _db
          .collection(_collection)
          .where('farm_id', isEqualTo: farmId)
          .orderBy('transaction_date', descending: true)
          .get();
      
      List<Map<String, dynamic>> transactions = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return data;
      }).toList();

      // Calculate simple summary
      double totalIncome = 0;
      double totalExpense = 0;
      for (var tx in transactions) {
        double amount = (tx['amount'] ?? 0).toDouble();
        if (tx['type'] == 'income') {
          totalIncome += amount;
        } else {
          totalExpense += amount;
        }
      }

      return {
        'success': true,
        'transactions': transactions,
        'summary': {
          'total_income': totalIncome,
          'total_expense': totalExpense,
          'balance': totalIncome - totalExpense,
        },
      };
    } catch (e) {
      developer.log('Financial error', error: e, name: 'FinancialService');
      return {'success': false, 'message': 'Failed to load finances: ${e.toString()}'};
    }
  }

  /// Add a new transaction
  static Future<Map<String, dynamic>> addTransaction({
    required String farmId,
    required String title,
    required double amount,
    required bool isIncome,
    required String categoryId,
  }) async {
    try {
      DocumentReference docRef = await _db.collection(_collection).add({
        'farm_id': farmId,
        'title': title,
        'amount': amount,
        'type': isIncome ? 'income' : 'expense',
        'category_id': categoryId,
        'transaction_date': DateTime.now().toIso8601String(),
        'user_id': AuthService.currentUser?.uid,
        'created_at': FieldValue.serverTimestamp(),
      });
      return {'success': true, 'id': docRef.id};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  /// Delete a transaction
  static Future<Map<String, dynamic>> deleteTransaction(String transactionId) async {
    try {
      await _db.collection(_collection).doc(transactionId).delete();
      return {'success': true};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  // Compatibility aliases
  static Future<Map<String, dynamic>> getTransactionsByFarm(String farmId) async => await getTransactions(farmId);
  static Future<Map<String, dynamic>> getCategories() async => {'success': true, 'data': []};
}
