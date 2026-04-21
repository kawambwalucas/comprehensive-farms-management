import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiClient {
  static const String _localIp = '192.168.137.1'; 
  static const String _productionUrl = ''; 
  static const bool _useProduction = false; 

  static String get baseUrl {
    if (_useProduction && _productionUrl.isNotEmpty) {
      return '$_productionUrl/api/v1';
    }
    if (kIsWeb) {
      return 'http://localhost:3000/api/v1';
    }
    return 'http://$_localIp:3000/api/v1';
  }

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static Map<String, String> _getHeaders({String? token}) {
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<String?> getToken() async {
    return await _storage.read(key: 'jwt_token');
  }

  static Future<void> saveToken(String token) async {
    await _storage.write(key: 'jwt_token', value: token);
  }

  static Future<void> clearToken() async {
    await _storage.delete(key: 'jwt_token');
  }

  static Future<Map<String, dynamic>> get({required String endpoint, bool requiresAuth = true}) async {
    try {
      final token = requiresAuth ? await getToken() : null;
      if (requiresAuth && (token == null || token.isEmpty)) {
        return {'success': false, 'message': 'Authentication required', 'statusCode': 401};
      }
      final url = Uri.parse('$baseUrl$endpoint');
      final response = await http.get(url, headers: _getHeaders(token: token)).timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Connection Error'};
    }
  }

  static Future<Map<String, dynamic>> post({required String endpoint, required Map<String, dynamic> body, bool requiresAuth = true}) async {
    try {
      final token = requiresAuth ? await getToken() : null;
      if (requiresAuth && (token == null || token.isEmpty)) {
        return {'success': false, 'message': 'Authentication required', 'statusCode': 401};
      }
      final url = Uri.parse('$baseUrl$endpoint');
      final response = await http.post(url, headers: _getHeaders(token: token), body: jsonEncode(body)).timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Connection Error'};
    }
  }

  // RESTORED: PUT METHOD
  static Future<Map<String, dynamic>> put({required String endpoint, required Map<String, dynamic> body, bool requiresAuth = true}) async {
    try {
      final token = requiresAuth ? await getToken() : null;
      if (requiresAuth && (token == null || token.isEmpty)) {
        return {'success': false, 'message': 'Authentication required', 'statusCode': 401};
      }
      final url = Uri.parse('$baseUrl$endpoint');
      final response = await http.put(url, headers: _getHeaders(token: token), body: jsonEncode(body)).timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Connection Error'};
    }
  }

  // RESTORED: DELETE METHOD
  static Future<Map<String, dynamic>> delete({required String endpoint, bool requiresAuth = true}) async {
    try {
      final token = requiresAuth ? await getToken() : null;
      if (requiresAuth && (token == null || token.isEmpty)) {
        return {'success': false, 'message': 'Authentication required', 'statusCode': 401};
      }
      final url = Uri.parse('$baseUrl$endpoint');
      final response = await http.delete(url, headers: _getHeaders(token: token)).timeout(const Duration(seconds: 15));
      return _handleResponse(response);
    } catch (e) {
      return {'success': false, 'message': 'Connection Error'};
    }
  }

  static Map<String, dynamic> _handleResponse(http.Response response) {
    try {
      final data = jsonDecode(response.body);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true, 'data': data, 'message': data['message'] ?? 'Success'};
      }
      return {'success': false, 'message': data['message'] ?? 'Error ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'message': 'Format Error'};
    }
  }

  static Future<bool> checkConnection() async {
    try {
      final url = Uri.parse('$baseUrl/health');
      final response = await http.get(url).timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
