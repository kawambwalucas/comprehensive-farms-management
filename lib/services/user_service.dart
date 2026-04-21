import 'api_client.dart';

/// User Service - Handles user profile and permission management
class UserService {
  /// Get current user profile
  static Future<Map<String, dynamic>> getCurrentUser() async {
    return await ApiClient.get(endpoint: '/users/profile');
  }

  /// Get user by ID
  static Future<Map<String, dynamic>> getUserById(String userId) async {
    return await ApiClient.get(endpoint: '/users/$userId');
  }

  /// Update user profile
  static Future<Map<String, dynamic>> updateProfile({
    required String userId,
    String? fullName,
    String? email,
    String? phoneNumber,
    String? profilePicture,
  }) async {
    final body = <String, dynamic>{};
    if (fullName != null) body['full_name'] = fullName;
    if (email != null) body['email'] = email;
    if (phoneNumber != null) body['phone_number'] = phoneNumber;
    if (profilePicture != null) body['profile_picture'] = profilePicture;

    return await ApiClient.put(endpoint: '/users/$userId', body: body);
  }

  /// Change user password
  static Future<Map<String, dynamic>> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    return await ApiClient.post(
      endpoint: '/users/$userId/change-password',
      body: {'current_password': currentPassword, 'new_password': newPassword},
    );
  }

  /// Get user permissions for a farm
  static Future<Map<String, dynamic>> getFarmPermissions(String farmId) async {
    return await ApiClient.get(endpoint: '/user-permissions?farmId=$farmId');
  }

  /// Get all users with access to a farm
  static Future<Map<String, dynamic>> getFarmUsers(String farmId) async {
    return await ApiClient.get(endpoint: '/users?farmId=$farmId');
  }

  /// Grant user permission for a farm
  static Future<Map<String, dynamic>> grantPermission({
    required String userId,
    required String farmId,
    required String role, // 'owner', 'manager', 'worker', 'viewer'
    List<String>? permissions,
  }) async {
    return await ApiClient.post(
      endpoint: '/user-permissions',
      body: {
        'user_id': userId,
        'farm_id': farmId,
        'role': role,
        'permissions': permissions ?? [],
      },
    );
  }

  /// Update user permission
  static Future<Map<String, dynamic>> updatePermission({
    required String permissionId,
    String? role,
    List<String>? permissions,
  }) async {
    final body = <String, dynamic>{};
    if (role != null) body['role'] = role;
    if (permissions != null) body['permissions'] = permissions;

    return await ApiClient.put(
      endpoint: '/user-permissions/$permissionId',
      body: body,
    );
  }

  /// Revoke user permission
  static Future<Map<String, dynamic>> revokePermission(
    String permissionId,
  ) async {
    return await ApiClient.delete(endpoint: '/user-permissions/$permissionId');
  }

  /// Get user role for a farm
  static Future<String?> getUserRoleForFarm(String farmId) async {
    try {
      final result = await ApiClient.get(endpoint: '/users/farm/$farmId/role');
      if (result['success'] == true) {
        final data = result['data'] as Map<String, dynamic>;
        return data['role'] as String?;
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Delete user account
  static Future<Map<String, dynamic>> deleteAccount(String userId) async {
    return await ApiClient.delete(endpoint: '/users/$userId');
  }
}
