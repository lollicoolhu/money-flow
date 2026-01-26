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
- Demo mode and server mode
- Linked users for shared accounting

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
- Vault data management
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
- ✅ Shared account data models ready
- 🚧 Backend API for linked users (in progress)
- 🚧 Shared account UI implementation (pending)

## Documentation

- [Flutter App README](moneyflow_flutter/README.md)
- [Server API README](server/README.md)
- [Shared Account Design](moneyflow_flutter/SHARED_ACCOUNT_DESIGN.md)
- [Implementation Status](moneyflow_flutter/SHARED_ACCOUNT_STATUS.md)
- [Android Build Guide](moneyflow_flutter/ANDROID_BUILD.md)

## License

MIT
