import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jwt_decoder/jwt_decoder.dart';
import 'api_client.dart';

class AuthService {
  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  // Check if user is authenticated
  static Future<bool> isAuthenticated() async {
    final token = await ApiClient.getToken();
    if (token == null) return false;

    // Check if token is expired
    try {
      if (JwtDecoder.isExpired(token)) {
        await logout();
        return false;
      }
      return true;
    } catch (e) {
      return false;
    }
  }

  // Get stored JWT token
  static Future<String?> getToken() async {
    return await ApiClient.getToken();
  }

  // Get user info from token
  static Future<Map<String, dynamic>?> getUserInfo() async {
    final token = await getToken();
    if (token == null) return null;

    try {
      return JwtDecoder.decode(token);
    } catch (e) {
      return null;
    }
  }

  // Sign up new user
  static Future<Map<String, dynamic>> signUp({
    required String email,
    required String phoneNumber,
    required String password,
    String? fullName,
  }) async {
    try {
      final resolvedFullName = (fullName ?? '').trim();
      final resolvedUsername = resolvedFullName.isNotEmpty
          ? resolvedFullName
          : email.split('@').first;

      final result = await ApiClient.post(
        endpoint: '/users/signup',
        body: {
          'username': resolvedUsername,
          'email': email,
          'phone': phoneNumber,
          'phone_number': phoneNumber,
          'password': password,
          'full_name': resolvedFullName,
        },
        requiresAuth: false,
      );

      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>;
        // Store JWT token from response
        if (data['token'] != null) {
          await ApiClient.saveToken(data['token'] as String);
          if (data['refreshToken'] != null) {
            await _storage.write(
              key: 'refresh_token',
              value: data['refreshToken'] as String,
            );
          }
        }
      }

      return result;
    } catch (e) {
      return {'success': false, 'message': 'Sign up error: ${e.toString()}'};
    }
  }

  // Login existing user (email or phone)
  static Future<Map<String, dynamic>> login({
    required String emailOrPhone,
    required String password,
  }) async {
    try {
      final result = await ApiClient.post(
        endpoint: '/users/login',
        body: {
          'emailOrPhone': emailOrPhone,
          'password': password,
        },
        requiresAuth: false,
      );

      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>;
        // Store JWT token from response
        if (data['token'] != null) {
          await ApiClient.saveToken(data['token'] as String);
          if (data['refreshToken'] != null) {
            await _storage.write(
              key: 'refresh_token',
              value: data['refreshToken'] as String,
            );
          }
        }
      }

      return result;
    } catch (e) {
      return {'success': false, 'message': 'Login error: ${e.toString()}'};
    }
  }

  // Logout user
  static Future<void> logout() async {
    await ApiClient.clearToken();
    await _storage.delete(key: 'refresh_token');
  }

  // Refresh JWT token
  static Future<bool> refreshToken() async {
    try {
      final refreshToken = await _storage.read(key: 'refresh_token');
      if (refreshToken == null) return false;

      final result = await ApiClient.post(
        endpoint: '/users/refresh-token',
        body: {'refreshToken': refreshToken},
        requiresAuth: false,
      );

      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>;
        if (data['token'] != null) {
          await ApiClient.saveToken(data['token'] as String);
          return true;
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Test connection to backend
  static Future<bool> testBackendConnection() async {
    return await ApiClient.checkConnection();
  }
}
