import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'farm_service.dart';
import 'crop_service.dart';
import 'livestock_service.dart';
import 'inventory_service.dart';
import 'financial_service.dart';
import 'activity_service.dart';

/// Data Service - Handles data fetching and caching
/// Fetches from backend API and optionally caches locally
class DataService {
  static const String _cropsKey = 'farm_crops';
  static const String _livestockKey = 'farm_livestock';
  static const String _inventoryKey = 'farm_inventory';
  static const String _financeKey = 'farm_finance';
  static const String _tasksKey = 'farm_tasks';
  static const String _farmsKey = 'farms';

  // ==================== CROPS ====================

  /// Load crops from backend API, with local caching fallback
  static Future<List<Map<String, dynamic>>> loadCrops(String farmId) async {
    try {
      final cropsList = await CropProductionService.getCropsByFarm(farmId);
      // Cache locally
      await saveCrops(cropsList);
      return cropsList;
    } catch (e) {
      // Fall back to local cache on error
      return await _loadCropsFromCache();
    }
  }

  /// Get crops from local cache
  static Future<List<Map<String, dynamic>>> _loadCropsFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_cropsKey);
    if (data != null) {
      try {
        final List<dynamic> decoded = jsonDecode(data);
        return decoded.map((item) => item as Map<String, dynamic>).toList();
      } catch (e) {
        return [];
      }
    }
    return [];
  }

  // Save crops data locally
  static Future<void> saveCrops(List<Map<String, dynamic>> crops) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cropsKey, jsonEncode(crops));
  }

  // ==================== LIVESTOCK ====================

  /// Load livestock from backend API, with local caching fallback
  static Future<List<Map<String, dynamic>>> loadLivestock(String farmId) async {
    try {
      final livestockList = await LivestockService.getLivestockByFarm(farmId);
      // Cache locally
      await saveLivestock(livestockList);
      return livestockList;
    } catch (e) {
      // Fall back to local cache on error
      return await _loadLivestockFromCache();
    }
  }

  /// Get livestock from local cache
  static Future<List<Map<String, dynamic>>> _loadLivestockFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_livestockKey);
    if (data != null) {
      try {
        final List<dynamic> decoded = jsonDecode(data);
        return decoded.map((item) => item as Map<String, dynamic>).toList();
      } catch (e) {
        return [];
      }
    }
    return [];
  }

  // Save livestock data locally
  static Future<void> saveLivestock(
    List<Map<String, dynamic>> livestock,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_livestockKey, jsonEncode(livestock));
  }

  // ==================== INVENTORY ====================

  /// Load inventory from backend API, with local caching fallback
  static Future<List<Map<String, dynamic>>> loadInventory(String farmId) async {
    try {
      final result = await InventoryService.getInventoryByFarm(farmId);
      if (result['success'] == true) {
        final List<dynamic> inventory = result['data'] ?? [];
        final inventoryList = inventory
            .map((item) => item as Map<String, dynamic>)
            .toList();

        // Cache locally
        await saveInventory(inventoryList);
        return inventoryList;
      }
    } catch (e) {
      // Fall back to local cache on error
    }

    return await _loadInventoryFromCache();
  }

  /// Get inventory from local cache
  static Future<List<Map<String, dynamic>>> _loadInventoryFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_inventoryKey);
    if (data != null) {
      try {
        final List<dynamic> decoded = jsonDecode(data);
        return decoded.map((item) => item as Map<String, dynamic>).toList();
      } catch (e) {
        return [];
      }
    }
    return [];
  }

  // Save inventory data locally
  static Future<void> saveInventory(
    List<Map<String, dynamic>> inventory,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_inventoryKey, jsonEncode(inventory));
  }

  // ==================== FINANCIAL ====================

  /// Load financial transactions from backend API, with local caching fallback
  static Future<List<Map<String, dynamic>>> loadFinancialTransactions(
    String farmId,
  ) async {
    try {
      final result = await FinancialService.getTransactions(farmId);
      if (result['success'] == true) {
        final transactionsList = (result['transactions'] as List)
            .map((item) => item as Map<String, dynamic>)
            .toList();

        // Cache locally
        await saveFinancialTransactions(transactionsList);
        return transactionsList;
      }
    } catch (e) {
      // Fall back to local cache on error
    }

    return await _loadFinancialTransactionsFromCache();
  }

  /// Get financial transactions from local cache
  static Future<List<Map<String, dynamic>>>
  _loadFinancialTransactionsFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_financeKey);
    if (data != null) {
      try {
        final List<dynamic> decoded = jsonDecode(data);
        return decoded.map((item) => item as Map<String, dynamic>).toList();
      } catch (e) {
        return [];
      }
    }
    return [];
  }

  // Save financial transactions locally
  static Future<void> saveFinancialTransactions(
    List<Map<String, dynamic>> transactions,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_financeKey, jsonEncode(transactions));
  }

  // ==================== ACTIVITIES/TASKS ====================

  /// Load activities from backend API, with local caching fallback
  static Future<List<Map<String, dynamic>>> loadActivities(
    String farmId,
  ) async {
    try {
      final result = await ActivityService.getActivitiesByFarm(farmId);
      if (result['success'] == true) {
        final activitiesList = (result['data'] as List)
            .map((item) => item as Map<String, dynamic>)
            .toList();

        // Cache locally
        await saveTasks(activitiesList);
        return activitiesList;
      }
    } catch (e) {
      // Fall back to local cache on error
    }

    return await _loadActivitiesFromCache();
  }

  /// Get activities from local cache
  static Future<List<Map<String, dynamic>>> _loadActivitiesFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_tasksKey);
    if (data != null) {
      try {
        final List<dynamic> decoded = jsonDecode(data);
        return decoded.map((item) => item as Map<String, dynamic>).toList();
      } catch (e) {
        return [];
      }
    }
    return [];
  }

  // Save tasks/activities locally
  static Future<void> saveTasks(List<Map<String, dynamic>> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tasksKey, jsonEncode(tasks));
  }

  // ==================== FARMS ====================

  /// Load all farms from backend API
  static Future<List<Map<String, dynamic>>> loadFarms() async {
    try {
      final farmsList = await FarmService.getAllFarms();
      // Cache locally
      await saveFarms(farmsList);
      return farmsList;
    } catch (e) {
      // Fall back to local cache on error
      return await _loadFarmsFromCache();
    }
  }

  /// Get farms from local cache
  static Future<List<Map<String, dynamic>>> _loadFarmsFromCache() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString(_farmsKey);
    if (data != null) {
      try {
        final List<dynamic> decoded = jsonDecode(data);
        return decoded.map((item) => item as Map<String, dynamic>).toList();
      } catch (e) {
        return [];
      }
    }
    return [];
  }

  // Save farms locally
  static Future<void> saveFarms(List<Map<String, dynamic>> farms) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_farmsKey, jsonEncode(farms));
  }

  // ==================== CACHE MANAGEMENT ====================

  // Clear all cached data
  static Future<void> clearAllData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cropsKey);
    await prefs.remove(_livestockKey);
    await prefs.remove(_inventoryKey);
    await prefs.remove(_financeKey);
    await prefs.remove(_tasksKey);
    await prefs.remove(_farmsKey);
  }

  // Clear specific farm data
  static Future<void> clearFarmData(String farmId) async {
    await clearAllData(); // Simple approach - can be optimized
  }

  // Force refresh all data from backend
  static Future<void> refreshAllData(String farmId) async {
    try {
      await Future.wait([
        loadCrops(farmId),
        loadLivestock(farmId),
        loadInventory(farmId),
        loadActivities(farmId),
        loadFinancialTransactions(farmId),
      ]);
    } catch (e) {
      // Silently fail but keep local cache
    }
  }
}
