
import { User, EncryptedVault } from '../types';

/**
 * 数据库服务：支持演示模式 (Mock) 和 自定义远程 API 模式
 */

const STORAGE_KEY_MOCK = 'MF_USE_MOCK_MODE';
const STORAGE_KEY_URL = 'MF_SERVER_URL';
const DEFAULT_URL = 'http://localhost:3000/api';

// 初始化配置
let useMock = localStorage.getItem(STORAGE_KEY_MOCK) === 'true';
let serverUrl = localStorage.getItem(STORAGE_KEY_URL) || DEFAULT_URL;

const sleep = (ms: number) => new Promise(resolve => setTimeout(resolve, ms));

const apiRequest = async (path: string, options: RequestInit = {}) => {
  if (useMock) {
    await sleep(600); 
    return mockHandler(path, options);
  }

  try {
    const response = await fetch(`${serverUrl}${path}`, {
      ...options,
      headers: { 'Content-Type': 'application/json', ...options.headers },
    });

    if (!response.ok) {
      if (response.status === 404 && path.includes('/user')) return null;
      throw new Error(`远程响应异常 (${response.status})`);
    }
    return response.json();
  } catch (err) {
    console.error('[Network Error]', err);
    throw new Error('无法连接至指定的服务器。请检查地址是否正确，或在下方开启“演示模式”直接体验。');
  }
};

const mockHandler = (path: string, options: any) => {
  const users = JSON.parse(localStorage.getItem('MOCK_CLOUD_USERS') || '[]');
  const vaults = JSON.parse(localStorage.getItem('MOCK_CLOUD_VAULTS') || '{}');

  if (path.startsWith('/auth/user')) {
    const url = new URL(path, 'http://x.com');
    const username = url.searchParams.get('username');
    return users.find((u: any) => u.username === username) || null;
  }

  if (path === '/auth/register') {
    const user = JSON.parse(options.body);
    if (users.find((u: any) => u.username === user.username)) throw new Error('该账号名已被占用');
    users.push(user);
    localStorage.setItem('MOCK_CLOUD_USERS', JSON.stringify(users));
    return { success: true };
  }

  if (path.startsWith('/vault?')) {
    const url = new URL(path, 'http://x.com');
    const username = url.searchParams.get('username');
    return vaults[username!] || null;
  }

  if (path === '/vault/save') {
    const { username, ...vault } = JSON.parse(options.body);
    vaults[username] = vault;
    localStorage.setItem('MOCK_CLOUD_VAULTS', JSON.stringify(vaults));
    return { success: true };
  }
};

export const DatabaseService = {
  get isMock() { return useMock; },
  get url() { return serverUrl; },

  setMockMode(enabled: boolean) {
    useMock = enabled;
    localStorage.setItem(STORAGE_KEY_MOCK, String(enabled));
  },

  setServerUrl(url: string) {
    serverUrl = url;
    localStorage.setItem(STORAGE_KEY_URL, url);
  },

  async findUser(username: string): Promise<User | null> {
    return await apiRequest(`/auth/user?username=${encodeURIComponent(username)}`);
  },

  async registerUser(user: User): Promise<void> {
    await apiRequest('/auth/register', {
      method: 'POST',
      body: JSON.stringify(user),
    });
  },

  async getVault(username: string): Promise<EncryptedVault | null> {
    return await apiRequest(`/vault?username=${encodeURIComponent(username)}`);
  },

  async saveVault(username: string, vault: EncryptedVault): Promise<void> {
    await apiRequest('/vault/save', {
      method: 'POST',
      body: JSON.stringify({ username, ...vault }),
    });
  }
};
