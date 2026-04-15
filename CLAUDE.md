# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

MoneyFlow is a multi-platform personal financial management application with:
- **Flutter frontend** (mobile, desktop, web)
- **Express.js + MongoDB backend** for cloud sync
- **Demo mode** with local SharedPreferences storage (no server required)

## Project Structure

```
moneyflow/
├── moneyflow_flutter/    # Flutter app (lib/, android/, ios/, macos/, web/)
│   ├── lib/
│   │   ├── models/       # Data models (account.dart, transaction.dart, user.dart)
│   │   ├── providers/     # State management (app_provider.dart)
│   │   ├── screens/       # UI screens
│   │   ├── services/      # Business logic (database_service.dart, encryption_service.dart)
│   │   ├── utils/        # Helpers (responsive.dart, amount_formatter.dart)
│   │   └── main.dart     # App entry point
├── server/                # Express.js API server
│   ├── server.js         # Main server
│   └── server-https.js   # HTTPS variant
└── admin/                # Admin panel
```

## Commands

### Backend
```bash
cd server
npm install
npm run dev    # Development with auto-reload
npm start      # Production
```

### Flutter App
```bash
cd moneyflow_flutter
flutter pub get
flutter run -d macos    # macOS desktop
flutter run -d ios       # iOS simulator
flutter run -d android   # Android
flutter run -d chrome     # Web
flutter build apk --release   # Android APK
```

### Test API
```bash
cd server && ./test-api.sh
```

## Architecture Notes

### Flutter App
- **State Management**: Provider pattern via `AppProvider` in `providers/app_provider.dart`
- **Data Flow**: Services → Provider → Screens
- **Dual Modes**: Demo mode (local SharedPreferences) vs Server mode (MongoDB)
- **Key Services**:
  - `database_service.dart` - API calls and local storage abstraction
  - `encryption_service.dart` - Password/key encryption
  - `backup_service.dart` - Export/import functionality
  - `biometric_service.dart` - Fingerprint/face authentication
  - `pin_service.dart` - PIN code management

### Server API
- **Auth**: `/api/auth/user`, `/api/auth/register`, `/api/auth/delete`
- **Data**: `/api/vault` (GET/POST for user data persistence)
- **Linked Users**: `/api/users/*` endpoints for multi-user features
- **Database**: MongoDB Atlas (connection via `MONGODB_URI` env var)

### Models
- `Account` - Bank accounts with balance tracking
- `Transaction` - Income/expense/transfer records
- `TransactionType` - Transaction categories

## Configuration

- Flutter API endpoint: `moneyflow_flutter/lib/constants.dart` → `API_BASE_URL`
- Server port: 3000 (default), configured via `PORT` env var
- Android emulator uses `http://10.0.2.2:3000` to reach host localhost
