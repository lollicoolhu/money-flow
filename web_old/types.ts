
export enum TransactionType {
  INCOME = 'INCOME',
  EXPENSE = 'EXPENSE',
  TRANSFER = 'TRANSFER'
}

export interface User {
  username: string;
  salt: string; // 用于密钥派生的随机盐
}

export interface Account {
  id: string;
  name: string;
  type: string;
  balance: number;
  recordedBalance?: number;
  color: string;
}

export interface Transaction {
  id: string;
  accountId: string;
  toAccountId?: string;
  type: TransactionType;
  amount: number;
  category: string;
  date: string;
  note: string;
}

export interface EncryptedVault {
  iv: string;
  data: string; // Base64 加密后的内容
}

export interface AppData {
  accounts: Account[];
  transactions: Transaction[];
}
