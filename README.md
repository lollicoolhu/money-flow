# MoneyFlow - 智能收支管家

A cross-platform personal finance management application with shared account support.

## Project Structure

```
moneyflow/
├── moneyflow_flutter/    # Flutter mobile/desktop app (main application)
├── server/               # Express.js backend API server
└── web_old/             # Legacy React web version (archived)
```

## Components

### 1. Flutter App (moneyflow_flutter/)
The main application supporting iOS, Android, macOS, Windows, and Web platforms.

**Features:**
- User authentication with encryption
- Account management (personal and shared accounts)
- Transaction tracking (income, expense, transfer)
- Dashboard with 12-month trend charts
- System ledger with monthly settlement
- Responsive UI (mobile, tablet, desktop)
- Server mode with MongoDB backend
- Linked users for shared accounting
- Shared account encryption with account ID-based keys

**Tech Stack:**
- Flutter 3.x
- Provider for state management
- Shared Preferences for local storage
- HTTP API integration
- PBKDF2 encryption

See [moneyflow_flutter/README.md](moneyflow_flutter/README.md) for details.

### 2. Backend Server (server/)
Express.js API server with MongoDB Atlas integration.

**Features:**
- User authentication
- Vault data management (encrypted personal data)
- Shared account data storage (encrypted with account ID keys)
- Linked users management
- User validation

**Tech Stack:**
- Node.js + Express
- MongoDB Atlas
- CORS support

See [server/README.md](server/README.md) for details.

### 3. Legacy Web App (web_old/)
Original React web version (archived, not actively maintained).

## Quick Start

### Flutter App
```bash
cd moneyflow_flutter
flutter pub get
flutter run
```

### Backend Server
```bash
cd server
npm install
npm run dev
```

## Development Status

- ✅ Flutter app core features complete
- ✅ Android APK build configured
- ✅ Data compatibility handling
- ✅ Backend API for linked users
- ✅ Shared account implementation (account ID-based key derivation)
- ✅ Shared account UI complete
- ⏳ Shared account testing (ready for manual testing)

## Shared Account Features

The application now supports shared accounts with the following capabilities:

- **Account Sharing**: Create accounts shared with linked users
- **Real-time Sync**: All shared users see the same data
- **Secure Encryption**: Data encrypted using account ID-derived keys
- **Transaction Tracking**: All users can add and view transactions
- **Dashboard Integration**: Shared accounts included in statistics
- **Visual Indicators**: Shared accounts marked with person icon

**Implementation**: Uses SHA-256(accountId) to derive fixed encryption keys, allowing all authorized users to access shared data without complex key exchange.

See [IMPLEMENTATION_COMPLETE.md](IMPLEMENTATION_COMPLETE.md) for full details.

## Documentation

- [Project Structure](PROJECT_STRUCTURE.md)
- [Quick Start Guide](QUICK_START.md)
- [Flutter App README](moneyflow_flutter/README.md)
- [Server API README](server/README.md)
- [Shared Account Design](SHARED_ACCOUNT_DESIGN.md)
- [Shared Account Implementation](SHARED_ACCOUNT_IMPLEMENTATION.md)
- [Implementation Complete](IMPLEMENTATION_COMPLETE.md)
- [Quick Test Guide](QUICK_TEST_GUIDE.md)
- [Complete Test Guide](TEST_SHARED_ACCOUNTS_COMPLETE.md)
- [Android Build Guide](moneyflow_flutter/ANDROID_BUILD.md)

## License

MIT
