# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

MoneyFlow is a multi-platform personal financial management application with:
- **Flutter frontend** (mobile, desktop, web) — main app in `moneyflow_flutter/`
- **Express.js + MongoDB backend** in `server/` for cloud sync
- **Demo mode** with local SharedPreferences storage (no server required)
- **Shared accounts** via virtual-user group encryption

## Commands

### Backend
```bash
cd server
npm install
npm run dev      # Development with nodemon auto-reload
npm start        # Production
npm run dev-https  # HTTPS development
npm run https      # HTTPS production
```

### Flutter App
```bash
cd moneyflow_flutter
flutter pub get
flutter analyze                    # Static analysis
flutter test                       # Run all tests
flutter test test/ledger_service_test.dart   # Run single test file
flutter pub run flutter_launcher_icons       # Regenerate app icons

# Development
flutter run -d macos      # macOS desktop (preferred for dev)
flutter run -d ios        # iOS simulator
flutter run -d android    # Android
flutter run -d chrome     # Web

# Release builds
flutter build apk --release          # Android APK
flutter build appbundle --release    # Android App Bundle
flutter build web --release          # Web
flutter build macos --release        # macOS
flutter build windows --release      # Windows
flutter build ios --release          # iOS
```

### Test API
```bash
cd server && ./test-api.sh    # Requires `jq` installed
```

## Architecture Notes

### Flutter App

**State Management**: Provider pattern via `AppProvider` (`providers/app_provider.dart`), which extends `ChangeNotifier`. The app wraps `MaterialApp` in `ChangeNotifierProvider` + `Consumer<AppProvider>` to enable dynamic theme switching.

**Data Flow**: `Services` → `AppProvider` (load/decrypt/notify) → `Screens`. `AppProvider` is the single source of truth for accounts, transactions, categories, and theme state.

**Dual Modes**: `DatabaseService` (`services/database_service.dart`) toggles between:
- **Demo/Mock mode** (`_useMock = true`): Uses `SharedPreferences` to simulate cloud storage locally. Mock handler `_mockHandler` emulates server responses entirely client-side.
- **Server mode** (`_useMock = false`): HTTP API calls to configurable server URL (default: `https://iwallet.2010100.xyz/api`).

The mode is set at login and persisted via `SharedPreferences` key `MF_USE_MOCK_MODE`.

**Encryption**: `EncryptionService` (`services/encryption_service.dart`) uses PBKDF2 (1000 iterations, SHA-256 HMAC, 32-byte key) + AES-CBC. User password is never stored; only the derived session key (`MF_SESSION_KEY` in SharedPreferences). Vault data on server is stored as `{iv, data}` blobs.

**Theme System**: Three theme modes (`wise`, `airbnb`, `premium`) × three brightness modes (`light`, `dark`, `system`). Defined in `theme/app_theme.dart`. The active theme is resolved in `main.dart` via `Consumer<AppProvider>` and applied to `MaterialApp.theme` / `darkTheme` / `themeMode`.

**Ledger Core**: `LedgerService` (`services/ledger_service.dart`) is a **pure function** service for balance calculations. Key operations:
- `applyTransaction(accounts, transaction)` — applies income/expense/transfer/adjustment to account balances
- `replaceTransaction(accounts, old, new)` — revert old + apply new
- `settleAll(accounts, date)` — generates system adjustment transactions for accounts where `recordedBalance != balance`
- `updateAccount(account, fields)` — immutable account update

`AppProvider` calls `LedgerService` and then persists the results via `DatabaseService.saveVault`.

**Backup & Platform Conditional Imports**: `BackupService` (`services/backup_service.dart`) uses Dart's conditional import pattern:
```dart
import 'backup_service_web.dart'
    if (dart.library.io) 'backup_service_stub.dart';
```
This separates file-system operations (native) from web download/share logic.

**Shared Groups**: `SharedGroupService` manages multi-user shared accounts via a "virtual user" pattern:
- Group ID: `shared_{sorted_usernames}` (e.g., `shared_alice_bob`)
- A random 32-byte password is generated per group; encrypted with each member's personal key and stored in their `encryptedGroupCredentials`
- All members derive the same group encryption key from the shared password + salt
- Group data is stored in the server vault under the virtual username

**Auto-login Flow** (`main.dart` `SplashScreen`):
1. `tryAutoLogin()` checks `MF_USERNAME` + `MF_SESSION_KEY` in SharedPreferences
2. Mock mode: auto-login as `local_user` with fixed salt
3. Server mode: verify user exists, then `login(user, sessionKey)`
4. If PIN is enabled (`PinService`), redirect to `PinScreen` before `HomeScreen`

**Version Conflict Handling**: Server vaults include a `version` field. `DatabaseService.saveVault` detects concurrent updates (HTTP 409) and throws `VaultConflictException`, which the UI surfaces as a sync-required message.

### Server API

- **Auth**: `GET /api/auth/user?username=`, `POST /api/auth/register`, `POST /api/auth/delete`
- **Vault**: `GET /api/vault?username=`, `POST /api/vault/save` (body: `{username, iv, data, version, updatedAt}`)
- **Linked Users**: `GET /api/users/check/:username`, `POST /api/users/link`, `GET /api/users/:username/linked`, `DELETE /api/users/link`
- **Health**: `GET /health` or `GET /api/health`

Database: MongoDB Atlas (env `MONGODB_URI`), database `moneyflow_db`. Collections: `users`, `vaults`.

CORS is configured in `server.js` with origin allowlist including `*.pages.dev` and `*.workers.dev`.

### Models

- `Account` — Bank accounts with `balance`, `recordedBalance` (for settlement), `color`, `includeInTotal`
- `Transaction` — Income/expense/transfer records with `accountId`, `toAccountId` (for transfers), `type`, `category`, `date`
- `TransactionType` — Enum: `income`, `expense`, `transfer`, `adjustment`
- `User` — `username`, `salt`, `linkedUsers` (legacy), `sharedGroupId`, `encryptedGroupCredentials`, `pendingInvites`
- `SharedGroup` — Group metadata for multi-user shared accounting

## Configuration

- **Flutter server URL**: `moneyflow_flutter/lib/services/database_service.dart` → `DatabaseService._defaultServerUrl` (default: `https://iwallet.2010100.xyz/api`). Changeable in-app via login screen settings.
- **Server port**: 3000 (default), configured via `PORT` env var
- **Android emulator**: uses `http://10.0.2.2:3000` to reach host localhost
- **Server env**: Copy `server/.env.example` to `server/.env` and set `MONGODB_URI`
