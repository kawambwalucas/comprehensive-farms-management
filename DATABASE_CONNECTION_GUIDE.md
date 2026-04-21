# Database Connection Setup Guide

This document outlines how the **comprehensive_farm_management_app** Flutter application is connected to the **CFarm_Management_System** backend database.

## Architecture Overview

```
┌─────────────────────────┐
│ Flutter Mobile App      │
│ (comprehensive_farm_    │
│  management_app)        │
└────────────┬────────────┘
             │ HTTP Requests
             ▼
┌─────────────────────────────────┐
│ API Layer (api_client.dart)    │
│ - Handles all HTTP requests    │
│ - Manages JWT authentication   │
│ - Error handling & timeouts    │
└────────────┬────────────────────┘
             │ http package
             ▼
┌────────────────────────────────┐
│ Node.js Express Backend        │
│ (CFarm_Management_System)      │
│ - API Endpoints (/api/v1)     │
│ - Route Controllers            │
│ - Middleware (Auth, Validation)│
└────────────┬────────────────────┘
             │ Connection Pool
             ▼
┌────────────────────────────────┐
│ MySQL Database                 │
│ - Farm Management Data         │
│ - User Accounts & Permissions  │
│ - Audit Logs & Transactions    │
└────────────────────────────────┘
```

## File Structure

### Backend (CFarm_Management_System)
```
CFarm_Managent_System/
├── server.js                 # Main Express application
├── config/
│   └── db.js                # MySQL connection pool configuration
├── routes/                  # API route handlers
├── controllers/             # Business logic for each module
├── db/                      # Database query functions
└── middleware/              # Authentication, validation, error handling
```

### Frontend (comprehensive_farm_management_app)
```
lib/
├── services/
│   ├── api_client.dart           # Main HTTP client with auth
│   ├── auth_service.dart         # User authentication
│   ├── user_service.dart         # User profile management
│   ├── farm_service.dart         # Farm operations
│   ├── crop_service.dart         # Crop production
│   ├── livestock_service.dart    # Livestock management
│   ├── inventory_service.dart    # Inventory tracking
│   ├── financial_service.dart    # Financial transactions
│   ├── labor_service.dart        # Labor records
│   ├── activity_service.dart     # Activities & tasks
│   └── data_service.dart         # Data fetching & caching
├── screens/                 # UI screens
└── main.dart               # App entry point
```

## Configuration

### API Endpoint Configuration

Edit [lib/services/api_client.dart](lib/services/api_client.dart) to set your backend URL:

```dart
static const String baseUrl = 'http://10.0.2.2:3000/api/v1';
```

**Set correct URL based on your environment:**

| Environment | URL |
|---|---|
| Android Emulator | `http://10.0.2.2:3000/api/v1` |
| iOS Simulator | `http://localhost:3000/api/v1` |
| Physical Device | `http://YOUR_COMPUTER_IP:3000/api/v1` |

### Backend Configuration

The backend requires environment variables in a `.env` file:

```env
DB_HOST=localhost
DB_USER=root
DB_PASSWORD=your_password
DB_NAME=cfarm_management
DB_PORT=3306
JWT_SECRET=your_jwt_secret
PORT=3000
```

## API Endpoints

The Flutter app communicates with these backend endpoints:

### Authentication
- `POST /api/v1/users/signup` - Register new user
- `POST /api/v1/users/login` - Login user
- `POST /api/v1/users/refresh-token` - Refresh JWT token

### User Management
- `GET /api/v1/users/profile` - Get current user profile
- `GET /api/v1/users/:id` - Get user by ID
- `PUT /api/v1/users/:id` - Update user profile
- `POST /api/v1/users/:id/change-password` - Change password
- `DELETE /api/v1/users/:id` - Delete account

### Farm Management
- `POST /api/v1/farms` - Create new farm
- `GET /api/v1/farms` - Get all user's farms
- `GET /api/v1/farms/:id` - Get farm details
- `GET /api/v1/farms/:id/summary` - Get farm dashboard summary
- `PUT /api/v1/farms/:id` - Update farm details
- `DELETE /api/v1/farms/:id` - Delete farm

### Crop Production
- `POST /api/v1/crop-production` - Add crop
- `GET /api/v1/crop-production?farmId=:id` - List crops by farm
- `GET /api/v1/crop-production/:id` - Get crop details
- `PUT /api/v1/crop-production/:id` - Update crop
- `DELETE /api/v1/crop-production/:id` - Delete crop

### Livestock Management
- `POST /api/v1/livestock` - Add livestock
- `GET /api/v1/livestock?farmId=:id` - List livestock by farm
- `GET /api/v1/livestock/:id` - Get livestock details
- `PUT /api/v1/livestock/:id` - Update livestock
- `DELETE /api/v1/livestock/:id` - Delete livestock
- `GET /api/v1/livestock-health-records?livestockId=:id` - Get health records
- `POST /api/v1/livestock-health-records` - Add health record

### Inventory
- `POST /api/v1/inventory` - Add inventory item
- `GET /api/v1/inventory?farmId=:id` - List inventory by farm
- `GET /api/v1/inventory/:id` - Get inventory item
- `PUT /api/v1/inventory/:id` - Update inventory item
- `DELETE /api/v1/inventory/:id` - Delete inventory item
- `GET /api/v1/inventory-categories` - Get categories
- `POST /api/v1/inventory-transactions` - Record transaction
- `GET /api/v1/inventory-transactions?inventoryId=:id` - List transactions

### Financial
- `POST /api/v1/financial-categories` - Create category
- `GET /api/v1/financial-categories` - List categories
- `POST /api/v1/financial-transactions` - Record transaction
- `GET /api/v1/financial-transactions?farmId=:id` - List transactions
- `PUT /api/v1/financial-transactions/:id` - Update transaction
- `DELETE /api/v1/financial-transactions/:id` - Delete transaction

### Labor Records
- `POST /api/v1/labor-records` - Add labor record
- `GET /api/v1/labor-records?farmId=:id` - List labor records
- `GET /api/v1/labor-records/:id` - Get labor record
- `PUT /api/v1/labor-records/:id` - Update labor record
- `DELETE /api/v1/labor-records/:id` - Delete labor record

### Activities
- `POST /api/v1/activities` - Create activity
- `GET /api/v1/activities?farmId=:id` - List activities
- `GET /api/v1/activities/:id` - Get activity details
- `PUT /api/v1/activities/:id` - Update activity
- `DELETE /api/v1/activities/:id` - Delete activity

### Audit Logs
- `GET /api/v1/audit-logs?farmId=:id` - Get audit logs
- `GET /api/v1/audit-logs?userId=:id` - Get user's audit logs

## Service Usage Examples

### Authentication Service

```dart
import 'package:comprehensive_farm_management_app/services/auth_service.dart';

// Login
final result = await AuthService.login(
  emailOrPhone: 'user@example.com',
  password: 'password123',
);

if (result['success']) {
  print('Login successful');
} else {
  print('Login failed: ${result['message']}');
}

// Check if authenticated
bool isAuth = await AuthService.isAuthenticated();

// Get user info
final userInfo = await AuthService.getUserInfo();

// Logout
await AuthService.logout();
```

### Farm Service

```dart
import 'package:comprehensive_farm_management_app/services/farm_service.dart';

// Get all farms
final result = await FarmService.getAllFarms();

// Get farm summary (dashboard)
final summary = await FarmService.getFarmSummary('farm_id_123');

// Create new farm
final newFarm = await FarmService.createFarm(
  farmName: 'My Farm',
  location: 'Lusaka, Zambia',
  description: 'A productive farm',
  totalArea: 50.5,
);
```

### Crop Service

```dart
import 'package:comprehensive_farm_management_app/services/crop_service.dart';

// Get crops for a farm
final crops = await CropProductionService.getCropsByFarm('farm_id_123');

// Create new crop
final newCrop = await CropProductionService.createCrop(
  farmId: 'farm_id_123',
  cropName: 'Maize',
  variety: 'SC403',
  areaPlanted: 10.0,
  plantedDate: '2024-01-15',
  expectedHarvestDate: '2024-05-15',
);
```

### Data Service (with API + Local Cache)

```dart
import 'package:comprehensive_farm_management_app/services/data_service.dart';

// Load crops from API with local cache fallback
final crops = await DataService.loadCrops('farm_id_123');

// Load livestock
final livestock = await DataService.loadLivestock('farm_id_123');

// Load all data for a farm
await DataService.refreshAllData('farm_id_123');

// Clear cache
await DataService.clearAllData();
```

## Authentication Flow

1. **User Signs Up/Logs In**
   - App sends credentials to `/users/signup` or `/users/login`
   - Backend validates and returns JWT token
   - App stores JWT in secure storage

2. **API Requests**
   - App includes JWT in `Authorization: Bearer {token}` header
   - Backend validates token for protected endpoints
   - If token expired, app refreshes it

3. **Token Refresh**
   - App detects 401 response or token expiry
   - Sends refresh token to `/users/refresh-token`
   - Gets new JWT token and retries request

4. **Logout**
   - App deletes JWT from secure storage
   - User redirected to login screen

## Error Handling

All API responses follow this format:

```json
{
  "success": true|false,
  "message": "Human-readable message",
  "statusCode": 200,
  "data": { ... }
}
```

### Common Status Codes
- `200` - Success
- `201` - Created
- `400` - Bad request (validation error)
- `401` - Unauthorized (invalid/expired token)
- `403` - Forbidden (no permission)
- `404` - Not found
- `500` - Server error

## Running the System

### Backend Setup

```bash
cd CFarm_Managent_System
npm install
# Create .env file with database credentials
node server.js
```

### Frontend Setup

```bash
cd comprehensive_farm_management_app
flutter pub get
flutter run
```

## Testing the Connection

```dart
// In main.dart or any service
final isConnected = await AuthService.testBackendConnection();
if (isConnected) {
  print('Connected to backend');
} else {
  print('Cannot reach backend');
}
```

## Data Synchronization

The app uses an **offline-first** approach:
1. Fetches data from backend API
2. Caches locally using SharedPreferences
3. If API fails, shows cached data
4. Syncs when connection restored

This ensures the app works even with poor connectivity.

## Security Considerations

- JWT tokens stored in `FlutterSecureStorage` (encrypted)
- 30-second timeout on all API requests
- Automatic logout on auth token expiry
- Input sanitization on backend
- CORS configured on backend

## Troubleshooting

### Cannot Connect to Backend
- Check API URL in [api_client.dart](lib/services/api_client.dart)
- Verify backend is running on correct port
- For physical device, use actual IP address

### 401 Unauthorized
- Token may be expired, try logging in again
- Check JWT secret matches on backend

### CORS Errors
- Ensure backend has `cors()` enabled (it does by default)

### Database Connection Issues
- Check `.env` file has correct credentials
- Verify MySQL is running
- Check database exists: `cfarm_management`

## Database Schema

The backend uses MySQL with tables for:
- `users` - User accounts
- `farms` - Farm information
- `crop_production` - Crop data
- `livestock` - Livestock records
- `livestock_health_records` - Health data
- `inventory` - Inventory items
- `inventory_categories` - Item categories
- `inventory_transactions` - Usage/additions
- `financial_transactions` - Income/expenses
- `financial_categories` - Transaction categories
- `labor_records` - Worker hours
- `activities` - Farm tasks
- `audit_logs` - Change history
- `user_permissions` - Access control

For detailed schema, check the backend database initialization script.
