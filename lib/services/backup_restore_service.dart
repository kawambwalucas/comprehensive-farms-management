import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'auth_service.dart';
import 'farm_service.dart';

class BackupRestoreService {
  static Future<void> backupData() async {
    try {
      final userInfo = await AuthService.getUserInfo();
      final farmData = await _getAllFarmData();
      final backupData = {
        'version': '1.0',
        'timestamp': DateTime.now().toIso8601String(),
        'user': {'info': userInfo},
        'farm_data': farmData,
      };
      final jsonString = jsonEncode(backupData);
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/agrimanager_backup.json');
      await file.writeAsString(jsonString);
      // ignore: deprecated_member_use
      await Share.shareXFiles([XFile(file.path)], text: 'AgriManager Backup');
    } catch (e) {
      debugPrint('Backup failed: $e');
    }
  }

  static Future<Map<String, dynamic>> _getAllFarmData() async {
    final farmData = <String, dynamic>{};
    try {
      final farmsResult = await FarmService.getFarmSummary('1');
      farmData['summary'] = farmsResult['data'];
    } catch (e) {
      debugPrint('Error getting farm data: $e');
    }
    return farmData;
  }

  static Future<void> restoreData(String jsonString) async {
    // Basic restore placeholder
  }
}
