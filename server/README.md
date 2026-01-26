# MoneyFlow Backend Server

Express.js backend API server for MoneyFlow application.

## Features

- User authentication (register, login, delete)
- Vault data management (save, retrieve)
- Linked users management (add, remove, list)
- User existence validation
- MongoDB Atlas integration

## Setup

1. Install dependencies:
   ```bash
   npm install
   ```

2. Configure environment:
   ```bash
   cp .env.example .env
   # Edit .env with your MongoDB connection string
   ```

3. Run the server:
   ```bash
   # Development mode with auto-reload
   npm run dev
   
   # Production mode
   npm start
   ```

## API Endpoints

### Authentication

- `GET /api/auth/user?username=<username>` - Get user info
- `POST /api/auth/register` - Register new user
- `POST /api/auth/delete` - Delete user account

### Vault

- `GET /api/vault?username=<username>` - Get user vault data
- `POST /api/vault/save` - Save user vault data

### Linked Users

- `GET /api/users/check/:username` - Check if user exists
- `POST /api/users/link` - Link two users
- `GET /api/users/:username/linked` - Get linked users list
- `DELETE /api/users/link` - Unlink users

## Default Port

Server runs on port 3000 by default. Configure via `PORT` environment variable.

## Database

Uses MongoDB Atlas with database name: `moneyflow_db`

Collections:
- `users` - User accounts and linked users
- `vaults` - User data (accounts, transactions)
