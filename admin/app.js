// MoneyFlow 管理后台 JavaScript

// 配置
let API_URL = localStorage.getItem('apiUrl') || 'http://localhost:2096';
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
