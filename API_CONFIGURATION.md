# API Configuration Guide - Backend Connection

## Overview

The comprehensive farm management app is now fully connected to the **CFarm_Management_System** backend database via a RESTful API.

## Configuration

### API Base URL

The API client is configured in [lib/services/api_client.dart](lib/services/api_client.dart):

```dart
static const String baseUrl = 'http://10.0.2.2:3000/api/v1';
```

### Environment-Specific URLs

Update the `baseUrl` constant based on your deployment environment:

| Environment | URL | Instructions |
|---|---|---|
| **Android Emulator** (Recommended for development) | `http://10.0.2.2:3000/api/v1` | Use this by default. `10.0.2.2` is the special alias for your host machine's localhost in Android emulator. |
| **iOS Simulator** | `http://localhost:3000/api/v1` | Change baseUrl to this when testing on iOS simulator. |
| **Physical Android Device** | `http://YOUR_IP:3000/api/v1` | Replace YOUR_IP with your computer's IP (e.g., `192.168.1.105`). Both device and PC must be on same network. |
| **Physical iOS Device** | `http://YOUR_IP:3000/api/v1` | Same as Android physical device. |

## Architecture

### API Layer
All API communication flows through [lib/services/api_client.dart](lib/services/api_client.dart):
- Handles all HTTP methods (GET, POST, PUT, DELETE)
- Manages JWT token storage and injection
- Implements error handling and timeouts
- Automatic token refresh on 401 (Unauthorized)

### Service Layer
Individual service classes handle specific domains:
- [auth_service.dart](lib/services/auth_service.dart) - Authentication
- [farm_service.dart](lib/services/farm_service.dart) - Farm operations
- [crop_service.dart](lib/services/crop_service.dart) - Crop production
- [livestock_service.dart](lib/services/livestock_service.dart) - Livestock
- [inventory_service.dart](lib/services/inventory_service.dart) - Inventory
- [financial_service.dart](lib/services/financial_service.dart) - Financial transactions
- [labor_service.dart](lib/services/labor_service.dart) - Labor records
- [activity_service.dart](lib/services/activity_service.dart) - Activities & audit logs
- [user_service.dart](lib/services/user_service.dart) - User management
- [data_service.dart](lib/services/data_service.dart) - Data fetch with local caching

### Data Caching Strategy
The app uses an **offline-first** approach via [data_service.dart](lib/services/data_service.dart):
1. Attempts to fetch fresh data from API
2. Caches locally using SharedPreferences
3. On API failure, returns cached data
4. User can refresh data with "Pull to Refresh" gestures

## Backend Requirements

### Server Configuration
The backend must be running and accessible:
```bash
cd CFarm_Managent_System
npm install
node server.js  # Runs on http://localhost:3000
```

### Environment Variables (.env file)
Create a `.env` file in the CFarm_Managent_System directory:
```env
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=your_mysql_password
DB_NAME=cfarm_management
DB_PORT=3306
JWT_SECRET=your_secret_key_for_jwt
PORT=3000
NODE_ENV=development
```

### Database
- **Type**: MySQL/MariaDB
- **Database Name**: `cfarm_management`
- **Tables**: 14+ tables for users, farms, crops, livestock, inventory, financial, labor, activities, audit logs, etc.

## API Endpoints

### Authentication Endpoints
```
POST   /api/v1/users/signup           Create new account
POST   /api/v1/users/login            Login with email/phone
POST   /api/v1/users/refresh-token    Refresh JWT token
GET    /api/v1/health                 Health check (no auth required)
```

### User & Farm Management
```
GET    /api/v1/users/profile          Get current user
GET    /api/v1/farms                  List user's farms
POST   /api/v1/farms                  Create farm
GET    /api/v1/farms/:id              Get farm details
GET    /api/v1/farms/:id/summary      Get farm dashboard summary
PUT    /api/v1/farms/:id              Update farm
DELETE /api/v1/farms/:id              Delete farm
```

### Crop Management
```
GET    /api/v1/crop-production?farmId=X     List crops
POST   /api/v1/crop-production               Create crop
GET    /api/v1/crop-production/:id           Get crop
PUT    /api/v1/crop-production/:id           Update crop
DELETE /api/v1/crop-production/:id           Delete crop
```

### Livestock Management
```
GET    /api/v1/livestock?farmId=X             List livestock
POST   /api/v1/livestock                      Add animal
GET    /api/v1/livestock/:id                  Get details
PUT    /api/v1/livestock/:id                  Update
DELETE /api/v1/livestock/:id                  Delete
GET    /api/v1/livestock-health-records?id=X  Get health records
POST   /api/v1/livestock-health-records       Add health record
```

### Inventory Management
```
GET    /api/v1/inventory?farmId=X             List inventory
POST   /api/v1/inventory                      Add item
GET    /api/v1/inventory/:id                  Get item
PUT    /api/v1/inventory/:id                  Update item
DELETE /api/v1/inventory/:id                  Delete item
GET    /api/v1/inventory-categories           Get categories
POST   /api/v1/inventory-transactions         Record transaction
GET    /api/v1/inventory-transactions?id=X   List transactions
```

### Financial Management
```
GET    /api/v1/financial-categories           List categories
POST   /api/v1/financial-categories           Create category
GET    /api/v1/financial-transactions?farmId=X  List transactions
POST   /api/v1/financial-transactions         Create transaction
PUT    /api/v1/financial-transactions/:id     Update transaction
DELETE /api/v1/financial-transactions/:id     Delete transaction
```

### Other Endpoints
```
GET    /api/v1/labor-records?farmId=X        List labor records
POST   /api/v1/labor-records                 Add record
GET    /api/v1/activities?farmId=X            List activities
POST   /api/v1/activities                    Create activity
GET    /api/v1/audit-logs?farmId=X            Get audit logs
```

## Testing the Connection

### 1. Verify Backend is Running
```bash
# From command line, test the health endpoint
curl http://localhost:3000/api/v1/health
# Should return: {"success": true, "message": "Farm Management API is running", ...}
```

### 2. Test in Flutter App
Add this to `main.dart` or any service:
```dart
import 'package:comprehensive_farm_management_app/services/auth_service.dart';

void testConnection() async {
  bool isConnected = await AuthService.testBackendConnection();
  print(isConnected ? 'Connected ✅' : 'Connection Failed ❌');
}
```

### 3. Check Network Traffic (Android)
```bash
flutter run -v  # See verbose logs
# Look for HTTP request logs to verify API calls
```

## Common Issues & Solutions

| Issue | Cause | Solution |
|---|---|---|
| `SocketException: Connection refused` | Backend not running | Start backend server: `node server.js` |
| `SocketException: getaddrinfo failed` | Wrong URL/IP | Update baseUrl in [api_client.dart](lib/services/api_client.dart) |
| `Future not completed within specified timeouts` | Slow network/backend | Check network connectivity and server performance |
| `401 Unauthorized` | Invalid/expired token | User must login again |
| `Cross-Origin issues` | Missing CORS headers | Backend has CORS enabled (default) |
| `Can't reach on physical device` | Using localhost | Use actual IP: `192.168.x.x` |

## Development Workflow

1. **Start backend**:
   ```bash
   cd CFarm_Managent_System
   npm install
   node server.js
   ```

2. **Update API URL** in [api_client.dart](lib/services/api_client.dart) if needed

3. **Start Flutter app**:
   ```bash
   cd comprehensive_farm_management_app
   flutter run
   ```

4. **Test login**: Use any credentials to test the connection

## Security

- **JWT Tokens**: Stored securely in `FlutterSecureStorage` (encrypted)
- **HTTPS**: Not required for local development, but necessary for production
- **CORS**: Configured on backend for mobile apps
- **Token Expiry**: Automatic refresh on 401 response
- **Input Validation**: Server-side validation on all endpoints
- **SQL Injection**: Protected via parameterized queries in backend

## Performance Optimization

- **Request Timeout**: 30 seconds (configurable in [api_client.dart](lib/services/api_client.dart))
- **Local Caching**: All data cached to SharedPreferences after fetch
- **Offline Support**: App works with cached data if network unavailable
- **Selective Sync**: Pull-to-refresh syncs only when needed

## Monitoring

Monitor API requests via Flutter DevTools or logcat:
```bash
# For Android
adb logcat | grep "http"

# For iOS (in Xcode console)
```

Backend logs available via:
```bash
tail -f /path/to/server.log  # If logging configured
# Or check console output when running 'node server.js'
```

## Migration Notes

The app was previously in **demo mode** (no backend connection). Now it's fully connected to the real database:
- Remove any hardcoded demo data
- Delete cached demo tokens: `SharedPreferences.getInstance().clear()`
- Test thoroughly with real backend before deploying to production

**See also**: [DATABASE_CONNECTION_GUIDE.md](DATABASE_CONNECTION_GUIDE.md) for complete architecture details.


