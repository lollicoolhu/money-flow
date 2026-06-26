// MoneyFlow 管理后台 JavaScript

// 配置
// 默认同源（''）：admin 由 Worker / Express 同源伺服时，请求走相对路径 /api/...
// 如需指向其他后端，在「系统设置」里填写完整地址。
let API_URL = localStorage.getItem('apiUrl') || '';
let isLoggedIn = false;

// DOM 元素
const loginPage = document.getElementById('loginPage');
const mainApp = document.getElementById('mainApp');
const loadingSpinner = document.getElementById('loadingSpinner');

// 初始化
document.addEventListener('DOMContentLoaded', () => {
  // 检查登录状态
  const sessionExpiry = localStorage.getItem('adminSessionExpiry');
  if (sessionExpiry && new Date().getTime() < parseInt(sessionExpiry)) {
    showMainApp();
  }
  
  // 绑定事件
  bindEvents();
  
  // 加载设置
  document.getElementById('apiUrl').value = API_URL;
});

// 绑定事件
function bindEvents() {
  // 登录表单
  document.getElementById('loginForm').addEventListener('submit', handleLogin);
  
  // 退出登录
  document.getElementById('logoutBtn').addEventListener('click', handleLogout);
  
  // 导航切换
  document.querySelectorAll('.sidebar-nav .nav-link[data-page]').forEach(link => {
    link.addEventListener('click', (e) => {
      e.preventDefault();
      switchPage(link.dataset.page);
    });
  });
  
  // 用户搜索
  document.getElementById('userSearch').addEventListener('input', (e) => {
    filterUsers(e.target.value);
  });
}

// 登录处理
async function handleLogin(e) {
  e.preventDefault();
  const password = document.getElementById('adminPassword').value;
  
  // 验证密码格式: 9527 + HHMM
  const now = new Date();
  const hours = now.getHours().toString().padStart(2, '0');
  const minutes = now.getMinutes().toString().padStart(2, '0');
  const expectedPwd = `9527${hours}${minutes}`;
  
  if (password === expectedPwd) {
    // 设置 session 有效期 1 小时
    localStorage.setItem('adminSessionExpiry', new Date().getTime() + 3600000);
    showMainApp();
    showToast('登录成功', 'success');
  } else {
    showToast('密码错误', 'danger');
  }
}

// 退出登录
function handleLogout(e) {
  e.preventDefault();
  localStorage.removeItem('adminSessionExpiry');
  isLoggedIn = false;
  mainApp.style.display = 'none';
  loginPage.style.display = 'flex';
  document.getElementById('adminPassword').value = '';
  showToast('已退出登录', 'info');
}

// 显示主界面
function showMainApp() {
  isLoggedIn = true;
  loginPage.style.display = 'none';
  mainApp.style.display = 'block';
  loadStats();
  loadUsers();
}

// 页面切换
function switchPage(page) {
  // 更新导航状态
  document.querySelectorAll('.sidebar-nav .nav-link').forEach(link => {
    link.classList.remove('active');
    if (link.dataset.page === page) {
      link.classList.add('active');
    }
  });
  
  // 切换页面内容
  document.querySelectorAll('.page-content').forEach(content => {
    content.style.display = 'none';
  });
  document.getElementById(`${page}Page`).style.display = 'block';
  
  // 加载数据
  if (page === 'dashboard') loadStats();
  if (page === 'users') loadUsers();
  if (page === 'decrypt') loadDecryptPage();
  if (page === 'database') loadDbInfo();
}

// 加载统计数据
async function loadStats() {
  showLoading();
  try {
    const [users, vaults] = await Promise.all([
      fetchAPI('/api/admin/users'),
      fetchAPI('/api/admin/vaults')
    ]);
    
    document.getElementById('totalUsers').textContent = users.length;
    document.getElementById('totalVaults').textContent = vaults.length;
    document.getElementById('activeUsers').textContent = vaults.filter(v => v.data).length;
    
    // 最近用户
    const recentUsers = users.slice(-5).reverse();
    renderRecentUsers(recentUsers, vaults);
  } catch (error) {
    showToast('加载统计数据失败: ' + error.message, 'danger');
  }
  hideLoading();
}

// 渲染最近用户
function renderRecentUsers(users, vaults) {
  const tbody = document.getElementById('recentUsersTable');
  if (users.length === 0) {
    tbody.innerHTML = '<tr><td colspan="3" class="text-center py-4 text-muted">暂无用户</td></tr>';
    return;
  }
  
  tbody.innerHTML = users.map(user => {
    const hasVault = vaults.some(v => v.username === user.username);
    const initial = user.username.charAt(0).toUpperCase();
    const createdAt = user.createdAt ? new Date(user.createdAt).toLocaleString('zh-CN') : '-';
    
    return `
      <tr>
        <td>
          <div class="d-flex align-items-center gap-3">
            <div class="user-avatar">${initial}</div>
            <span>${user.username}</span>
          </div>
        </td>
        <td>${createdAt}</td>
        <td>
          <span class="badge-status ${hasVault ? 'badge-active' : 'badge-inactive'}">
            ${hasVault ? '有数据' : '无数据'}
          </span>
        </td>
      </tr>
    `;
  }).join('');
}

// 用户数据缓存
let allUsers = [];
let allVaults = [];

// 加载用户列表
async function loadUsers() {
  showLoading();
  try {
    [allUsers, allVaults] = await Promise.all([
      fetchAPI('/api/admin/users'),
      fetchAPI('/api/admin/vaults')
    ]);
    renderUsers(allUsers);
  } catch (error) {
    showToast('加载用户列表失败: ' + error.message, 'danger');
  }
  hideLoading();
}

// 渲染用户列表
function renderUsers(users) {
  const tbody = document.getElementById('usersTable');
  if (users.length === 0) {
    tbody.innerHTML = '<tr><td colspan="5" class="text-center py-4 text-muted">暂无用户</td></tr>';
    return;
  }
  
  tbody.innerHTML = users.map(user => {
    const vault = allVaults.find(v => v.username === user.username);
    const hasData = vault && vault.data;
    const initial = user.username.charAt(0).toUpperCase();
    const createdAt = user.createdAt ? new Date(user.createdAt).toLocaleString('zh-CN') : '-';
    
    return `
      <tr>
        <td>
          <div class="d-flex align-items-center gap-3">
            <div class="user-avatar">${initial}</div>
          </div>
        </td>
        <td><strong>${user.username}</strong></td>
        <td>${createdAt}</td>
        <td>
          <span class="badge-status ${hasData ? 'badge-active' : 'badge-inactive'}">
            ${hasData ? '有数据' : '无数据'}
          </span>
        </td>
        <td>
          <button class="btn btn-sm btn-outline-primary btn-action me-1" onclick="viewUser('${user.username}')">
            <i class="bi bi-eye"></i>
          </button>
          <button class="btn btn-sm btn-outline-danger btn-action" onclick="confirmDelete('${user.username}')">
            <i class="bi bi-trash"></i>
          </button>
        </td>
      </tr>
    `;
  }).join('');
}

// 过滤用户
function filterUsers(keyword) {
  const filtered = allUsers.filter(user => 
    user.username.toLowerCase().includes(keyword.toLowerCase())
  );
  renderUsers(filtered);
}

// 查看用户详情
async function viewUser(username) {
  showLoading();
  try {
    const user = allUsers.find(u => u.username === username);
    const vault = allVaults.find(v => v.username === username);
    
    let vaultInfo = '无数据';
    if (vault && vault.data) {
      // 尝试解析数据大小
      const dataSize = JSON.stringify(vault).length;
      vaultInfo = `
        <p><strong>数据大小:</strong> ${formatBytes(dataSize)}</p>
        <p><strong>最后更新:</strong> ${vault.updatedAt ? new Date(vault.updatedAt).toLocaleString('zh-CN') : '-'}</p>
        <details class="mt-3">
          <summary class="text-muted" style="cursor: pointer;">查看原始数据</summary>
          <pre class="bg-light p-3 mt-2" style="max-height: 300px; overflow: auto; font-size: 12px;">${JSON.stringify(vault, null, 2)}</pre>
        </details>
      `;
    }
    
    document.getElementById('userDetailContent').innerHTML = `
      <div class="row">
        <div class="col-md-6">
          <h6 class="text-muted mb-3">用户信息</h6>
          <p><strong>用户名:</strong> ${user.username}</p>
          <p><strong>注册时间:</strong> ${user.createdAt ? new Date(user.createdAt).toLocaleString('zh-CN') : '-'}</p>
        </div>
        <div class="col-md-6">
          <h6 class="text-muted mb-3">数据信息</h6>
          ${vaultInfo}
        </div>
      </div>
    `;
    
    new bootstrap.Modal(document.getElementById('userDetailModal')).show();
  } catch (error) {
    showToast('加载用户详情失败: ' + error.message, 'danger');
  }
  hideLoading();
}

// 确认删除
let deleteTargetUsername = '';
function confirmDelete(username) {
  deleteTargetUsername = username;
  document.getElementById('deleteUsername').textContent = username;
  new bootstrap.Modal(document.getElementById('deleteModal')).show();
}

// 执行删除
document.getElementById('confirmDeleteBtn').addEventListener('click', async () => {
  if (!deleteTargetUsername) return;
  
  showLoading();
  try {
    // 生成当前时分的验证码
    const now = new Date();
    const hours = now.getHours().toString().padStart(2, '0');
    const minutes = now.getMinutes().toString().padStart(2, '0');
    const pwd = `9527${hours}${minutes}`;
    
    const response = await fetch(`${API_URL}/api/auth/delete`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ username: deleteTargetUsername, pwd })
    });
    
    const result = await response.json();
    if (result.success) {
      showToast('用户删除成功', 'success');
      bootstrap.Modal.getInstance(document.getElementById('deleteModal')).hide();
      loadUsers();
      loadStats();
    } else {
      showToast('删除失败: ' + result.message, 'danger');
    }
  } catch (error) {
    showToast('删除失败: ' + error.message, 'danger');
  }
  hideLoading();
});

// 清理重复用户
async function cleanupDuplicates() {
  if (!confirm('确定要清理重复用户吗？将保留每个用户名最早的记录。')) {
    return;
  }
  
  showLoading();
  try {
    const response = await fetch(`${API_URL}/api/admin/cleanup-duplicates`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' }
    });
    const result = await response.json();
    if (result.success) {
      showToast(result.message, 'success');
      loadUsers();
      loadStats();
    } else {
      showToast('清理失败: ' + result.message, 'danger');
    }
  } catch (error) {
    showToast('清理失败: ' + error.message, 'danger');
  }
  hideLoading();
}

// 保存设置
function saveSettings() {
  const apiUrl = document.getElementById('apiUrl').value.trim();
  if (apiUrl) {
    API_URL = apiUrl;
    localStorage.setItem('apiUrl', apiUrl);
    showToast('设置已保存', 'success');
  }
}

// API 请求封装
async function fetchAPI(endpoint) {
  const response = await fetch(`${API_URL}${endpoint}`);
  if (!response.ok) {
    throw new Error(`HTTP ${response.status}`);
  }
  return response.json();
}

// 显示/隐藏 Loading
function showLoading() {
  loadingSpinner.classList.add('show');
}

function hideLoading() {
  loadingSpinner.classList.remove('show');
}

// Toast 提示
function showToast(message, type = 'info') {
  const container = document.getElementById('toastContainer');
  const id = 'toast-' + Date.now();
  
  const icons = {
    success: 'check-circle-fill',
    danger: 'exclamation-triangle-fill',
    warning: 'exclamation-circle-fill',
    info: 'info-circle-fill'
  };
  
  const toast = document.createElement('div');
  toast.className = `toast show`;
  toast.id = id;
  toast.innerHTML = `
    <div class="toast-header bg-${type} text-white">
      <i class="bi bi-${icons[type]} me-2"></i>
      <strong class="me-auto">提示</strong>
      <button type="button" class="btn-close btn-close-white" data-bs-dismiss="toast"></button>
    </div>
    <div class="toast-body">${message}</div>
  `;
  
  container.appendChild(toast);
  
  // 3秒后自动消失
  setTimeout(() => {
    toast.remove();
  }, 3000);
}

// 格式化字节
function formatBytes(bytes) {
  if (bytes === 0) return '0 B';
  const k = 1024;
  const sizes = ['B', 'KB', 'MB', 'GB'];
  const i = Math.floor(Math.log(bytes) / Math.log(k));
  return parseFloat((bytes / Math.pow(k, i)).toFixed(2)) + ' ' + sizes[i];
}

// ==================== 数据解析功能 ====================

// 加载解密页面
async function loadDecryptPage() {
  if (allUsers.length === 0) {
    await loadUsers();
  }
  
  const select = document.getElementById('decryptUsername');
  select.innerHTML = '<option value="">-- 选择用户 --</option>' + 
    allUsers.map(u => `<option value="${u.username}">${u.username}</option>`).join('');
}

// 解密后的数据缓存
let decryptedDataCache = null;

// 解密用户数据
async function decryptUserData() {
  const username = document.getElementById('decryptUsername').value;
  const password = document.getElementById('decryptPassword').value;
  
  if (!username) {
    showToast('请选择用户', 'warning');
    return;
  }
  if (!password) {
    showToast('请输入用户密码', 'warning');
    return;
  }
  
  showLoading();
  try {
    // 获取用户信息（包含 salt）
    const user = allUsers.find(u => u.username === username);
    if (!user || !user.salt) {
      showToast('找不到用户或用户没有 salt', 'warning');
      hideLoading();
      return;
    }
    
    // 获取用户的 vault 数据
    const vault = allVaults.find(v => v.username === username);
    if (!vault || !vault.data || !vault.iv) {
      showToast('该用户没有加密数据', 'warning');
      hideLoading();
      return;
    }
    
    // 解密数据 - 传入 {iv, data} 对象和用户的 salt
    const encryptedObj = { iv: vault.iv, data: vault.data };
    const decrypted = await decryptVaultData(encryptedObj, user.salt, password);
    decryptedDataCache = decrypted;
    
    // 显示结果
    displayDecryptedData(decrypted);
    showToast('解密成功', 'success');
  } catch (error) {
    console.error('Decrypt error:', error);
    showToast('解密失败: 密码错误或数据损坏', 'danger');
    document.getElementById('decryptResult').innerHTML = `
      <div class="alert alert-danger">
        <i class="bi bi-exclamation-triangle me-2"></i>
        解密失败: ${error.message}
      </div>
    `;
    document.getElementById('decryptStats').style.display = 'none';
  }
  hideLoading();
}

// AES-CBC 解密 (与 Flutter encrypt 包兼容)
async function decryptVaultData(encryptedObj, saltBase64, password) {
  // encryptedObj 包含 {iv, data}
  const ivBase64 = encryptedObj.iv;
  const dataBase64 = encryptedObj.data;
  
  if (!ivBase64 || !dataBase64) {
    throw new Error('数据格式错误：缺少 iv 或 data 字段');
  }
  
  // 解码 salt
  const salt = base64ToArrayBuffer(saltBase64);
  
  // 从密码派生密钥 (PBKDF2, 1000 iterations, SHA-256)
  const keyMaterial = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(password),
    'PBKDF2',
    false,
    ['deriveBits', 'deriveKey']
  );
  
  const key = await crypto.subtle.deriveKey(
    {
      name: 'PBKDF2',
      salt: salt,
      iterations: 1000,  // Flutter 使用 1000 次迭代
      hash: 'SHA-256'
    },
    keyMaterial,
    { name: 'AES-CBC', length: 256 },
    false,
    ['decrypt']
  );
  
  // 解码 IV 和密文
  const iv = base64ToArrayBuffer(ivBase64);
  const ciphertext = base64ToArrayBuffer(dataBase64);
  
  // 解密 (AES-CBC)
  const decryptedBuffer = await crypto.subtle.decrypt(
    { name: 'AES-CBC', iv: new Uint8Array(iv) },
    key,
    ciphertext
  );
  
  // 解码为 JSON
  const decryptedText = new TextDecoder().decode(decryptedBuffer);
  return JSON.parse(decryptedText);
}

// Base64 转 ArrayBuffer
function base64ToArrayBuffer(base64) {
  const binaryString = atob(base64);
  const bytes = new Uint8Array(binaryString.length);
  for (let i = 0; i < binaryString.length; i++) {
    bytes[i] = binaryString.charCodeAt(i);
  }
  return bytes.buffer;
}

// 显示解密后的数据
function displayDecryptedData(data) {
  const resultDiv = document.getElementById('decryptResult');
  
  // 格式化 JSON 显示
  const formattedJson = JSON.stringify(data, null, 2);
  
  resultDiv.innerHTML = `
    <ul class="nav nav-tabs mb-3" role="tablist">
      <li class="nav-item">
        <button class="nav-link active" data-bs-toggle="tab" data-bs-target="#tabOverview">概览</button>
      </li>
      <li class="nav-item">
        <button class="nav-link" data-bs-toggle="tab" data-bs-target="#tabAccounts">账户</button>
      </li>
      <li class="nav-item">
        <button class="nav-link" data-bs-toggle="tab" data-bs-target="#tabTransactions">交易</button>
      </li>
      <li class="nav-item">
        <button class="nav-link" data-bs-toggle="tab" data-bs-target="#tabRaw">原始数据</button>
      </li>
    </ul>
    <div class="tab-content">
      <div class="tab-pane fade show active" id="tabOverview">
        ${renderOverview(data)}
      </div>
      <div class="tab-pane fade" id="tabAccounts">
        ${renderAccounts(data.accounts || [])}
      </div>
      <div class="tab-pane fade" id="tabTransactions">
        ${renderTransactions(data.transactions || [])}
      </div>
      <div class="tab-pane fade" id="tabRaw">
        <pre class="bg-light p-3" style="max-height: 500px; overflow: auto; font-size: 12px;">${escapeHtml(formattedJson)}</pre>
      </div>
    </div>
  `;
  
  // 更新统计
  updateDecryptStats(data);
}

// 渲染概览
function renderOverview(data) {
  const accounts = data.accounts || [];
  const transactions = data.transactions || [];
  const categories = data.categories || [];
  
  const totalBalance = accounts.reduce((sum, acc) => sum + (acc.balance || 0), 0);
  const totalIncome = transactions.filter(t => t.type === 'income').reduce((sum, t) => sum + (t.amount || 0), 0);
  const totalExpense = transactions.filter(t => t.type === 'expense').reduce((sum, t) => sum + (t.amount || 0), 0);
  
  return `
    <div class="row g-3">
      <div class="col-md-6">
        <div class="card bg-light">
          <div class="card-body">
            <h6 class="text-muted">账户总览</h6>
            <p class="mb-1">账户数量: <strong>${accounts.length}</strong></p>
            <p class="mb-1">总余额: <strong class="${totalBalance >= 0 ? 'text-success' : 'text-danger'}">¥${totalBalance.toFixed(2)}</strong></p>
          </div>
        </div>
      </div>
      <div class="col-md-6">
        <div class="card bg-light">
          <div class="card-body">
            <h6 class="text-muted">交易总览</h6>
            <p class="mb-1">交易数量: <strong>${transactions.length}</strong></p>
            <p class="mb-1">总收入: <strong class="text-success">¥${totalIncome.toFixed(2)}</strong></p>
            <p class="mb-0">总支出: <strong class="text-danger">¥${totalExpense.toFixed(2)}</strong></p>
          </div>
        </div>
      </div>
      <div class="col-md-6">
        <div class="card bg-light">
          <div class="card-body">
            <h6 class="text-muted">分类</h6>
            <p class="mb-1">收入分类: <strong>${categories.filter(c => c.type === 'income').length}</strong></p>
            <p class="mb-0">支出分类: <strong>${categories.filter(c => c.type === 'expense').length}</strong></p>
          </div>
        </div>
      </div>
      <div class="col-md-6">
        <div class="card bg-light">
          <div class="card-body">
            <h6 class="text-muted">其他数据</h6>
            <p class="mb-1">系统账本: <strong>${(data.systemLedgers || []).length}</strong></p>
            <p class="mb-0">设置项: <strong>${Object.keys(data.settings || {}).length}</strong></p>
          </div>
        </div>
      </div>
    </div>
  `;
}

// 渲染账户列表
function renderAccounts(accounts) {
  if (accounts.length === 0) {
    return '<p class="text-muted text-center py-4">暂无账户数据</p>';
  }
  
  return `
    <div class="table-responsive">
      <table class="table table-sm">
        <thead>
          <tr>
            <th>账户名</th>
            <th>类型</th>
            <th>余额</th>
            <th>备注</th>
          </tr>
        </thead>
        <tbody>
          ${accounts.map(acc => `
            <tr>
              <td><strong>${escapeHtml(acc.name || '-')}</strong></td>
              <td>${escapeHtml(acc.type || '-')}</td>
              <td class="${(acc.balance || 0) >= 0 ? 'text-success' : 'text-danger'}">¥${(acc.balance || 0).toFixed(2)}</td>
              <td>${escapeHtml(acc.note || '-')}</td>
            </tr>
          `).join('')}
        </tbody>
      </table>
    </div>
  `;
}

// 渲染交易列表
function renderTransactions(transactions) {
  if (transactions.length === 0) {
    return '<p class="text-muted text-center py-4">暂无交易数据</p>';
  }
  
  // 只显示最近50条
  const recent = transactions.slice(-50).reverse();
  
  return `
    <p class="text-muted small">显示最近 ${recent.length} 条（共 ${transactions.length} 条）</p>
    <div class="table-responsive" style="max-height: 400px; overflow: auto;">
      <table class="table table-sm">
        <thead>
          <tr>
            <th>日期</th>
            <th>类型</th>
            <th>分类</th>
            <th>金额</th>
            <th>备注</th>
          </tr>
        </thead>
        <tbody>
          ${recent.map(t => `
            <tr>
              <td>${t.date || '-'}</td>
              <td>
                <span class="badge ${t.type === 'income' ? 'bg-success' : t.type === 'expense' ? 'bg-danger' : 'bg-secondary'}">
                  ${t.type === 'income' ? '收入' : t.type === 'expense' ? '支出' : '转账'}
                </span>
              </td>
              <td>${escapeHtml(t.category || '-')}</td>
              <td class="${t.type === 'income' ? 'text-success' : 'text-danger'}">
                ${t.type === 'income' ? '+' : '-'}¥${(t.amount || 0).toFixed(2)}
              </td>
              <td>${escapeHtml(t.note || '-')}</td>
            </tr>
          `).join('')}
        </tbody>
      </table>
    </div>
  `;
}

// 更新统计数据
function updateDecryptStats(data) {
  const accounts = data.accounts || [];
  const transactions = data.transactions || [];
  const categories = data.categories || [];
  const totalBalance = accounts.reduce((sum, acc) => sum + (acc.balance || 0), 0);
  
  document.getElementById('statAccounts').textContent = accounts.length;
  document.getElementById('statTransactions').textContent = transactions.length;
  document.getElementById('statCategories').textContent = categories.length;
  document.getElementById('statBalance').textContent = '¥' + totalBalance.toFixed(0);
  document.getElementById('decryptStats').style.display = 'block';
}

// 复制解密数据
function copyDecryptedData() {
  if (!decryptedDataCache) {
    showToast('没有可复制的数据', 'warning');
    return;
  }
  
  const text = JSON.stringify(decryptedDataCache, null, 2);
  navigator.clipboard.writeText(text).then(() => {
    showToast('已复制到剪贴板', 'success');
  }).catch(() => {
    showToast('复制失败', 'danger');
  });
}

// 下载解密数据
function downloadDecryptedData() {
  if (!decryptedDataCache) {
    showToast('没有可下载的数据', 'warning');
    return;
  }
  
  const username = document.getElementById('decryptUsername').value;
  const text = JSON.stringify(decryptedDataCache, null, 2);
  const blob = new Blob([text], { type: 'application/json' });
  const url = URL.createObjectURL(blob);
  
  const a = document.createElement('a');
  a.href = url;
  a.download = `moneyflow_${username}_${new Date().toISOString().slice(0,10)}.json`;
  a.click();
  
  URL.revokeObjectURL(url);
  showToast('下载已开始', 'success');
}

// ==================== 数据库管理功能 ====================

// 加载数据库信息
async function loadDbInfo() {
  const el = document.getElementById('dbInfoContent');
  el.innerHTML = '<div class="col-12 text-muted">加载中…</div>';
  try {
    const info = await fetchAPI('/api/admin/db/info');
    el.innerHTML = `
      <div class="col-sm-6 col-lg-3">
        <div class="p-3 bg-light rounded text-center">
          <div class="h3 text-primary mb-1">${info.users}</div>
          <div class="text-muted small">用户数</div>
        </div>
      </div>
      <div class="col-sm-6 col-lg-3">
        <div class="p-3 bg-light rounded text-center">
          <div class="h3 text-success mb-1">${info.vaults}</div>
          <div class="text-muted small">Vault 数</div>
        </div>
      </div>
      <div class="col-sm-6 col-lg-3">
        <div class="p-3 bg-light rounded text-center">
          <div class="h3 text-warning mb-1">${info.dbSize != null ? formatBytes(info.dbSize) : '-'}</div>
          <div class="text-muted small">文件大小</div>
        </div>
      </div>
      <div class="col-sm-6 col-lg-3">
        <div class="p-3 bg-light rounded">
          <div class="small text-muted mb-1">数据库路径</div>
          <code class="small" style="word-break:break-all">${escapeHtml(info.dbPath)}</code>
        </div>
      </div>
    `;
  } catch (e) {
    el.innerHTML = `<div class="col-12"><div class="alert alert-danger mb-0">加载失败：${e.message}</div></div>`;
  }
}

// 下载 JSON 备份
function downloadDump() {
  const url = `${API_URL}/api/admin/db/dump`;
  const a = document.createElement('a');
  a.href = url;
  a.download = '';
  a.click();
  showToast('备份下载已开始', 'success');
}

// 从 JSON 备份恢复
async function restoreFromJson() {
  const fileInput = document.getElementById('restoreFile');
  const resultEl = document.getElementById('restoreResult');

  if (!fileInput.files.length) {
    showToast('请先选择备份文件', 'warning');
    return;
  }

  if (!confirm('确认从备份文件恢复？操作为幂等 UPSERT，不会删除现有多余记录，但会覆盖同 username 的数据。')) return;

  showLoading();
  resultEl.className = 'd-none';
  try {
    const text = await fileInput.files[0].text();
    const dump = JSON.parse(text);

    if (!dump.users || !dump.vaults) {
      throw new Error('文件格式错误：缺少 users 或 vaults 字段');
    }

    const res = await fetch(`${API_URL}/api/admin/db/restore`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ users: dump.users, vaults: dump.vaults }),
    });
    const result = await res.json();

    if (result.success) {
      resultEl.className = 'alert alert-success';
      resultEl.textContent = result.message;
      showToast('恢复成功', 'success');
      loadDbInfo();
    } else {
      throw new Error(result.message);
    }
  } catch (e) {
    resultEl.className = 'alert alert-danger';
    resultEl.textContent = '恢复失败：' + e.message;
    showToast('恢复失败', 'danger');
  }
  hideLoading();
}

// 执行 MongoDB 迁移
async function runMongoMigration() {
  const mongoUri    = document.getElementById('mongoUri').value.trim();
  const mongoDbName = document.getElementById('mongoDbName').value.trim() || 'moneyflow_db';
  const logEl       = document.getElementById('migrateLog');
  const logContent  = document.getElementById('migrateLogContent');
  const btn         = document.getElementById('migrateBtn');

  if (!mongoUri) { showToast('请输入 MongoDB URI', 'warning'); return; }
  if (!confirm('确认从 MongoDB 迁移数据到 SQLite？操作幂等，但会覆盖 SQLite 中同 username 的现有数据。')) return;

  btn.disabled = true;
  logEl.classList.remove('d-none');
  logContent.textContent = '正在连接，请稍候…\n';
  showLoading();

  try {
    const res = await fetch(`${API_URL}/api/admin/db/migrate-mongo`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ mongoUri, mongoDbName }),
    });
    const result = await res.json();

    logContent.textContent = (result.log || []).join('\n');

    if (result.success) {
      logContent.textContent += '\n\n✅ 全部完成';
      showToast('迁移成功', 'success');
      loadDbInfo();
    } else {
      logContent.textContent += `\n\n❌ 失败：${result.message}`;
      showToast('迁移失败：' + result.message, 'danger');
    }
  } catch (e) {
    logContent.textContent += `\n❌ 网络错误：${e.message}`;
    showToast('迁移失败', 'danger');
  }

  btn.disabled = false;
  hideLoading();
}

// HTML 转义
function escapeHtml(text) {
  if (!text) return '';
  const div = document.createElement('div');
  div.textContent = text;
  return div.innerHTML;
}
