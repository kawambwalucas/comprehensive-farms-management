# Frontend Integration - Profile Management in Flutter

## Overview
After successful login/signup, the app stores the user profile locally and can access it throughout the app lifecycle.

## Architecture

### 1. Profile Service (`profile_service.dart`)
Manages user profile state with secure storage.

```dart
// Store profile after login
final profile = UserProfile.fromJson(apiResponse['data']['profile']);
await ProfileService.saveProfile(profile);

// Retrieve profile anytime
final profile = await ProfileService.getProfile();

// Clear profile on logout
await ProfileService.clearProfile();
```

### 2. Auth Service (`auth_service.dart`)
Updated to automatically store profile on successful authentication.

```dart
// Login - automatically stores both token and profile
final result = await AuthService.login(
  emailOrPhone: 'user@example.com',
  password: 'password123',
);

if (result['success']) {
  // Profile is automatically stored by AuthService
  // Access it via ProfileService
}
```

## User Profile Model

```dart
class UserProfile {
  final int userId;
  final int farmId;
  final String username;
  final String email;
  final String fullName;
  final String? phone;
  final String userRole;      // 'owner', 'manager', 'user'
  final int? departmentId;
  final String? departmentName;
  final bool isActive;
  final DateTime? lastLogin;  // Updated after each login
  final DateTime createdAt;
  final DateTime? updatedAt;
}
```

## Implementation Flow

### After Login Example

```dart
class LoginScreen extends StatefulWidget {
  // ... controller definitions ...

  Future<void> _handleLogin() async {
    final result = await AuthService.login(
      emailOrPhone: _emailOrPhoneController.text.trim(),
      password: _passwordController.text,
    );

    if (result['success'] == true) {
      // Profile is now stored in ProfileService automatically
      // Access it like this:
      final profile = await ProfileService.getProfile();
      
      debugPrint('Logged in as: ${profile?.fullName}');
      debugPrint('Farm ID: ${profile?.farmId}');
      debugPrint('Role: ${profile?.userRole}');
      debugPrint('Last Login: ${profile?.lastLogin}');

      // Navigate to home
      Navigator.of(context).pushReplacementNamed('/home');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Login failed')),
      );
    }
  }
}
```

## Usage Examples

### 1. Access Profile Information
```dart
// Get full profile
final profile = await ProfileService.getProfile();
print('User: ${profile?.fullName}');
print('Email: ${profile?.email}');
print('Role: ${profile?.userRole}');

// Get specific fields
final userId = await ProfileService.getUserId();
final farmId = await ProfileService.getFarmId();
final role = await ProfileService.getUserRole();
final fullName = await ProfileService.getFullName();
```

### 2. Update Last Login (local)
```dart
// After fetching fresh profile from backend
await ProfileService.updateLastLogin(DateTime.now());
```

### 3. Update Profile Fields (local)
```dart
// Update local profile cache without syncing to backend
await ProfileService.updateProfileLocal(
  fullName: 'John Updated',
  phone: '+1234567890',
  departmentName: 'Sales',
  departmentId: 5,
);
```

### 4. Clear Profile on Logout
```dart
Future<void> _handleLogout() async {
  await AuthService.logout();  // Automatically clears profile
  Navigator.of(context).pushReplacementNamed('/login');
}
```

## Using Profile in Widgets

### Example: Dashboard Widget
```dart
class DashboardHeader extends StatefulWidget {
  @override
  State<DashboardHeader> createState() => _DashboardHeaderState();
}

class _DashboardHeaderState extends State<DashboardHeader> {
  UserProfile? _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final profile = await ProfileService.getProfile();
    setState(() => _profile = profile);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Welcome, ${_profile?.fullName ?? "User"}!',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text(
          'Role: ${_profile?.userRole ?? "N/A"}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Text(
          'Last Login: ${_profile?.lastLogin?.toString() ?? "N/A"}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
```

### Example: Profile Screen
```dart
class ProfileScreen extends StatefulWidget {
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<UserProfile?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = ProfileService.getProfile();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<UserProfile?>(
      future: _profileFuture,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(child: CircularProgressIndicator());
        }

        final profile = snapshot.data;
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  title: Text('Full Name'),
                  subtitle: Text(profile?.fullName ?? 'N/A'),
                ),
                ListTile(
                  title: Text('Email'),
                  subtitle: Text(profile?.email ?? 'N/A'),
                ),
                ListTile(
                  title: Text('Username'),
                  subtitle: Text(profile?.username ?? 'N/A'),
                ),
                ListTile(
                  title: Text('Phone'),
                  subtitle: Text(profile?.phone ?? 'Not set'),
                ),
                ListTile(
                  title: Text('Role'),
                  subtitle: Text(profile?.userRole ?? 'N/A'),
                ),
                ListTile(
                  title: Text('Farm ID'),
                  subtitle: Text(profile?.farmId.toString() ?? 'N/A'),
                ),
                ListTile(
                  title: Text('Department'),
                  subtitle: Text(profile?.departmentName ?? 'Not assigned'),
                ),
                ListTile(
                  title: Text('Last Login'),
                  subtitle: Text(
                    profile?.lastLogin?.toLocal().toString() ?? 'Never',
                  ),
                ),
                ListTile(
                  title: Text('Member Since'),
                  subtitle: Text(
                    profile?.createdAt.toLocal().toString() ?? 'N/A',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
```

## State Management with Provider (Optional)

For larger apps, consider using Provider for profile state:

```dart
import 'package:provider/provider.dart';

class ProfileProvider extends ChangeNotifier {
  UserProfile? _profile;

  UserProfile? get profile => _profile;

  Future<void> loadProfile() async {
    _profile = await ProfileService.getProfile();
    notifyListeners();
  }

  Future<void> logout() async {
    await AuthService.logout();
    _profile = null;
    notifyListeners();
  }
}

// Usage in Widget
context.read<ProfileProvider>().loadProfile();
final profile = context.watch<ProfileProvider>().profile;
```

## API Response Example

### Backend Login Response
```json
{
  "success": true,
  "message": "Login successful",
  "data": {
    "token": "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...",
    "profile": {
      "user_id": 1,
      "farm_id": 1,
      "username": "john_doe",
      "email": "john@example.com",
      "full_name": "John Doe",
      "phone": "+1234567890",
      "user_role": "owner",
      "department_id": 1,
      "department_name": "Management",
      "is_active": true,
      "last_login": "2026-04-01T14:30:00Z",
      "created_at": "2025-01-15T10:00:00Z",
      "updated_at": "2026-04-01T14:30:00Z"
    }
  }
}
```

## File Structure
```
lib/
├── services/
│   ├── auth_service.dart     (Updated ✅)
│   ├── profile_service.dart  (New ✅)
│   ├── api_client.dart
│   └── ...
├── screens/
│   ├── auth/
│   │   ├── login_screen.dart
│   │   └── signup_screen.dart
│   ├── profile_screen.dart
│   └── ...
└── main.dart
```

## Backend Integration Checklist

✅ Backend returns complete profile in login response
✅ last_login timestamp updated automatically
✅ Profile includes all user fields
✅ Sensitive data (password_hash) removed
✅ JWT token included in response

## Frontend Implementation Checklist

✅ ProfileService created with UserProfile model
✅ AuthService updated to store profile on success
✅ Profile stored in secure storage
✅ Profile cleared on logout
✅ Methods to access profile information
✅ Example widgets showing profile usage

## Security Notes

🔒 **Profile Storage:**
- Stored in FlutterSecureStorage (encrypted)
- Cleared on logout
- Never contains password_hash

🔒 **Token Storage:**
- JWT token stored separately in secure storage
- 24-hour expiration
- Automatically cleared on logout

## Troubleshooting

### Profile returns null
```dart
// Check if user is actually logged in
final authenticated = await AuthService.isAuthenticated();
if (!authenticated) {
  // Redirect to login
}
```

### Profile doesn't update after backend changes
```dart
// Refresh profile from backend
final freshProfile = await UserService.getCurrentUser();
if (freshProfile['success']) {
  final profile = UserProfile.fromJson(freshProfile['data']);
  await ProfileService.saveProfile(profile);
}
```

## Next Steps

1. **Implement profile editing:**
   ```dart
   await UserService.updateProfile(
     userId: profile.userId.toString(),
     fullName: newName,
   );
   ```

2. **Add profile refresh on app resume:**
   ```dart
   @override
   void didChangeAppLifecycleState(AppLifecycleState state) {
     if (state == AppLifecycleState.resumed) {
       _refreshProfile();
     }
   }
   ```

3. **Implement profile caching strategy:**
   - Cache expiration time
   - Background refresh
   - Conditional updates
