// MoneyFlow 管理后台 JavaScript

let API_URL = localStorage.getItem('apiUrl') || '';
let adminToken = localStorage.getItem('adminToken') || '';

// DOM 元素
const loginPage   = document.getElementById('loginPage');
const mainApp     = document.getElementById('mainApp');
const loadingSpinner = document.getElementById('loadingSpinner');

// ── 初始化 ────────────────────────────────────────────────────
document.addEventListener('DOMContentLoaded', () => {
  // 清除旧版密码登录的 session（兼容升级）
  localStorage.removeItem('adminSessionExpiry');
  document.getElementById('apiUrl').value = API_URL;
  bindEvents();
  checkTOTPStatus();
});

function bindEvents() {
  document.getElementById('logoutBtn').addEventListener('click', handleLogout);
  document.querySelectorAll('.sidebar-nav .nav-link[data-page]').forEach(link => {
    link.addEventListener('click', (e) => { e.preventDefault(); switchPage(link.dataset.page); });
  });
  document.getElementById('userSearch').addEventListener('input', (e) => filterUsers(e.target.value));
  document.getElementById('loginForm').addEventListener('submit', handleTOTPLogin);
  document.getElementById('setupConfirmForm').addEventListener('submit', handleSetupConfirm);
}

// ── TOTP 登录流程 ─────────────────────────────────────────────

/** 启动时检测 TOTP 是否已配置 */
async function checkTOTPStatus() {
  try {
    const res = await fetch(`${API_URL}/api/admin/totp/status`);
    const data = await res.json();
    if (data.configured) {
      showLoginScreen();
    } else {
      await initTOTPSetup();
    }
  } catch {
    showLoginScreen(); // 网络错误也先显示登录
  }
}

/** 首次 Setup：请求生成密钥并显示二维码 */
async function initTOTPSetup() {
  const res = await fetch(`${API_URL}/api/admin/totp/init`, { method: 'POST', headers: { 'Content-Type': 'application/json' } });
  const data = await res.json();
  if (!data.success) { showToast(data.message, 'danger'); return; }

  document.getElementById('totpSecretDisplay').textContent = data.secret;

  // 生成二维码（qrcodejs）
  const container = document.getElementById('qrCanvas');
  container.innerHTML = '';
  new QRCode(container, {
    text: data.otpauth,
    width: 200,
    height: 200,
    colorDark: '#000000',
    colorLight: '#ffffff',
  });

  showScreen('screenSetup');
}

function showScreen(id) {
  ['screenChecking', 'screenSetup', 'screenLogin'].forEach(s => {
    document.getElementById(s).style.display = s === id ? 'block' : 'none';
  });
}

function showLoginScreen()  { showScreen('screenLogin'); }
function showSetupQR()      { document.getElementById('setupStep1').style.display = 'block'; document.getElementById('setupStep2').style.display = 'none'; }
function showSetupConfirm() { document.getElementById('setupStep1').style.display = 'none'; document.getElementById('setupStep2').style.display = 'block'; document.getElementById('setupCode').focus(); }

/** 确认 Setup：验证第一个 TOTP 码 */
async function handleSetupConfirm(e) {
  e.preventDefault();
  const code = document.getElementById('setupCode').value.trim();
  showLoading();
  try {
    const res = await fetch(`${API_URL}/api/admin/totp/confirm`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ code }),
    });
    const data = await res.json();
    if (data.success) {
      showToast('两步验证配置完成！请重新登录', 'success');
      document.getElementById('setupCode').value = '';
      showLoginScreen();
    } else {
      showToast(data.message || '验证码错误', 'danger');
      document.getElementById('setupCode').value = '';
      document.getElementById('setupCode').focus();
    }
  } catch (err) {
    showToast('请求失败: ' + err.message, 'danger');
  }
  hideLoading();
}

/** 正常登录：提交 TOTP 码 */
async function handleTOTPLogin(e) {
  e.preventDefault();
  const code = document.getElementById('totpCode').value.trim();
  showLoading();
  try {
    const res = await fetch(`${API_URL}/api/admin/login`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ code }),
    });
    const data = await res.json();
    if (data.success && data.token) {
      adminToken = data.token;
      localStorage.setItem('adminToken', adminToken);
      document.getElementById('totpCode').value = '';
      showMainApp();
      showToast('登录成功', 'success');
    } else {
      showToast(data.message || '验证码错误', 'danger');
      document.getElementById('totpCode').value = '';
      document.getElementById('totpCode').focus();
    }
  } catch (err) {
    showToast('请求失败: ' + err.message, 'danger');
  }
  hideLoading();
}

function handleLogout(e) {
  e.preventDefault();
  adminToken = '';
  localStorage.removeItem('adminToken');
  mainApp.style.display = 'none';
  loginPage.style.display = 'flex';
  showLoginScreen();
  showToast('已退出登录', 'info');
}

async function resetTOTP() {
  if (!confirm('重置后需要重新扫码绑定，确认继续？')) return;
  showLoading();
  try {
    const res = await fetchAPI('/api/admin/totp/reset', 'POST');
    if (res.success) {
      showToast('TOTP 已重置', 'success');
      handleLogout({ preventDefault: () => {} });
      await initTOTPSetup();
    } else {
      showToast(res.message, 'danger');
    }
  } catch (err) {
    showToast('重置失败: ' + err.message, 'danger');
  }
  hideLoading();
}

function showMainApp() {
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
    const [users, vaults, records] = await Promise.all([
      fetchAPI('/api/admin/users'),
      fetchAPI('/api/admin/vaults'),
      fetchAPI('/api/admin/records'),
    ]);

    // 已迁移用户（有 records 的用户名集合）
    const migratedUsernames = new Set(records.map(r => r.username));

    document.getElementById('totalUsers').textContent = users.length;
    document.getElementById('totalVaults').textContent = vaults.length;
    document.getElementById('activeUsers').textContent = vaults.filter(v => v.data).length;

    // 新增：迁移状态卡片（若元素存在则更新）
    const migratedEl = document.getElementById('totalMigrated');
    if (migratedEl) {
      migratedEl.textContent = migratedUsernames.size + ' / ' + users.length;
    }
    const totalRecordsEl = document.getElementById('totalRecords');
    if (totalRecordsEl) {
      const total = records.reduce((s, r) => s + (r.total || 0), 0);
      totalRecordsEl.textContent = total;
    }

    // 最近用户
    const recentUsers = users.slice(-5).reverse();
    renderRecentUsers(recentUsers, vaults, migratedUsernames);
  } catch (error) {
    showToast('加载统计数据失败: ' + error.message, 'danger');
  }
  hideLoading();
}

// 渲染最近用户
function renderRecentUsers(users, vaults, migratedUsernames = new Set()) {
  const tbody = document.getElementById('recentUsersTable');
  if (users.length === 0) {
    tbody.innerHTML = '<tr><td colspan="4" class="text-center py-4 text-muted">暂无用户</td></tr>';
    return;
  }

  tbody.innerHTML = users.map(user => {
    const hasVault = vaults.some(v => v.username === user.username);
    const isMigrated = migratedUsernames.has(user.username);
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
        <td>
          <span class="badge-status ${isMigrated ? 'badge-active' : 'badge-inactive'}">
            ${isMigrated ? '✅ 已迁移' : '⏳ 未迁移'}
          </span>
        </td>
      </tr>
    `;
  }).join('');
}

// 用户数据缓存
let allUsers = [];
let allVaults = [];
let allRecordStats = [];

// 加载用户列表
async function loadUsers() {
  showLoading();
  try {
    [allUsers, allVaults, allRecordStats] = await Promise.all([
      fetchAPI('/api/admin/users'),
      fetchAPI('/api/admin/vaults'),
      fetchAPI('/api/admin/records'),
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
    tbody.innerHTML = '<tr><td colspan="6" class="text-center py-4 text-muted">暂无用户</td></tr>';
    return;
  }

  tbody.innerHTML = users.map(user => {
    const vault = allVaults.find(v => v.username === user.username);
    const hasData = vault && vault.data;
    const recStat = allRecordStats.find(r => r.username === user.username);
    const isMigrated = !!recStat;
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
          <span class="badge-status ${isMigrated ? 'badge-active' : 'badge-inactive'}" title="${isMigrated ? `共 ${recStat.total} 条 (账户:${recStat.accounts} 交易:${recStat.transactions}) cursor:${recStat.cursor}` : '尚未登录新版本'}">
            ${isMigrated ? `✅ ${recStat.total} 条` : '⏳ 未迁移'}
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
    const recStat = allRecordStats.find(r => r.username === username);

    // ── 旧 Vault（折叠，次要）──────────────────────────────────
    let vaultInfo = '<p class="text-muted mb-0">无数据</p>';
    if (vault && vault.data) {
      const dataSize = JSON.stringify(vault).length;
      vaultInfo = `
        <p><strong>数据大小:</strong> ${formatBytes(dataSize)}</p>
        <p><strong>最后更新:</strong> ${vault.updatedAt ? new Date(vault.updatedAt).toLocaleString('zh-CN') : '-'}</p>
        <details>
          <summary class="text-muted small" style="cursor:pointer;">查看原始 Vault JSON</summary>
          <pre class="bg-light p-2 mt-2 rounded" style="max-height:200px;overflow:auto;font-size:11px;">${escapeHtml(JSON.stringify(vault, null, 2))}</pre>
        </details>
      `;
    }

    // ── 阶段二 Records ─────────────────────────────────────────
    let recordsInfo = '<p class="text-muted">⏳ 尚未迁移（用户未登录新版本）</p>';
    if (recStat) {
      // 拉取该用户的所有 records 明细
      let recordsDetailHtml = '';
      try {
        const recs = await fetchAPI(`/api/admin/records/${encodeURIComponent(username)}`);
        if (recs && recs.length > 0) {
          const accounts     = recs.filter(r => r.type === 'account'     && !r.deleted);
          const transactions = recs.filter(r => r.type === 'transaction' && !r.deleted);
          const meta         = recs.filter(r => r.type === 'meta'        && !r.deleted);
          const deleted      = recs.filter(r => r.deleted);

          recordsDetailHtml = `
            <details class="mt-2" open>
              <summary style="cursor:pointer;font-weight:600;">📊 Records 明细</summary>
              <div class="mt-2">
                <ul class="nav nav-tabs nav-sm mb-2" id="recTabs-${username}" role="tablist">
                  <li class="nav-item"><button class="nav-link active py-1 px-2 small" data-bs-toggle="tab" data-bs-target="#rt-accounts-${username}">账户 (${accounts.length})</button></li>
                  <li class="nav-item"><button class="nav-link py-1 px-2 small"         data-bs-toggle="tab" data-bs-target="#rt-txs-${username}">交易 (${transactions.length})</button></li>
                  <li class="nav-item"><button class="nav-link py-1 px-2 small"         data-bs-toggle="tab" data-bs-target="#rt-meta-${username}">Meta (${meta.length})</button></li>
                  <li class="nav-item"><button class="nav-link py-1 px-2 small"         data-bs-toggle="tab" data-bs-target="#rt-deleted-${username}">墓碑 (${deleted.length})</button></li>
                  <li class="nav-item"><button class="nav-link py-1 px-2 small"         data-bs-toggle="tab" data-bs-target="#rt-raw-${username}">原始 JSON</button></li>
                </ul>
                <div class="tab-content">
                  <div class="tab-pane fade show active" id="rt-accounts-${username}">
                    ${renderRecordRows(accounts, 'account')}
                  </div>
                  <div class="tab-pane fade" id="rt-txs-${username}">
                    ${renderRecordRows(transactions, 'transaction')}
                  </div>
                  <div class="tab-pane fade" id="rt-meta-${username}">
                    ${renderRecordRows(meta, 'meta')}
                  </div>
                  <div class="tab-pane fade" id="rt-deleted-${username}">
                    ${renderRecordRows(deleted, 'tombstone')}
                  </div>
                  <div class="tab-pane fade" id="rt-raw-${username}">
                    <pre class="bg-light p-2 rounded" style="max-height:300px;overflow:auto;font-size:11px;">${escapeHtml(JSON.stringify(recs, null, 2))}</pre>
                  </div>
                </div>
              </div>
            </details>
          `;
        }
      } catch (_) { /* 接口未就绪时静默 */ }

      recordsInfo = `
        <p><strong>迁移状态:</strong> <span class="text-success">✅ 已迁移</span></p>
        <p class="mb-1">
          <strong>总计:</strong> ${recStat.total} 条
          &nbsp;|&nbsp; 账户: ${recStat.accounts}
          &nbsp;|&nbsp; 交易: ${recStat.transactions}
          &nbsp;|&nbsp; 墓碑: ${recStat.deleted}
        </p>
        <p><strong>游标 (last_seq):</strong> ${recStat.cursor}
          &nbsp;&nbsp;<strong>最后同步:</strong> ${recStat.last_updated ? new Date(recStat.last_updated).toLocaleString('zh-CN') : '-'}
        </p>
        ${recordsDetailHtml}
      `;
    }

    document.getElementById('userDetailContent').innerHTML = `
      <!-- 用户信息 -->
      <div class="detail-section">
        <div class="detail-section-title"><i class="bi bi-person-circle me-2"></i>用户信息</div>
        <div class="d-flex gap-4">
          <p class="mb-0"><span class="text-muted small">用户名</span><br><strong>${escapeHtml(user.username)}</strong></p>
          <p class="mb-0"><span class="text-muted small">注册时间</span><br><span>${user.createdAt ? new Date(user.createdAt).toLocaleString('zh-CN') : '-'}</span></p>
        </div>
      </div>

      <!-- Records 阶段二 -->
      <div class="detail-section">
        <div class="detail-section-title">
          <i class="bi bi-database-check me-2 text-success"></i>Records
          <span class="badge bg-success ms-1" style="font-size:10px;vertical-align:middle;">阶段二</span>
        </div>
        ${recordsInfo}
      </div>

      <!-- 旧 Vault -->
      <div class="detail-section detail-section-muted">
        <details>
          <summary class="detail-section-title" style="cursor:pointer;list-style:none;display:flex;align-items:center;">
            <i class="bi bi-archive me-2 text-secondary"></i>
            <span class="text-secondary">旧 Vault</span>
            <span class="badge bg-secondary ms-2" style="font-size:10px;vertical-align:middle;">已弃用</span>
            <i class="bi bi-chevron-down ms-auto text-muted" style="font-size:12px;"></i>
          </summary>
          <div class="mt-3">${vaultInfo}</div>
        </details>
      </div>
    `;

    new bootstrap.Modal(document.getElementById('userDetailModal')).show();
  } catch (error) {
    showToast('加载用户详情失败: ' + error.message, 'danger');
  }
  hideLoading();
}

/** 渲染 records 行列表 */
function renderRecordRows(recs, kind) {
  if (!recs.length) return '<p class="text-muted small py-2 mb-0">无数据</p>';
  return `
    <div class="table-responsive" style="max-height:220px;overflow:auto;">
      <table class="table table-sm table-hover mb-0" style="font-size:12px;">
        <thead><tr>
          <th>record_id</th>
          ${kind === 'tombstone' ? '<th>type</th>' : ''}
          <th>version</th><th>seq</th>
          <th>密文</th>
          <th>更新时间</th>
        </tr></thead>
        <tbody>
          ${recs.map(r => `
            <tr class="${r.deleted ? 'text-muted' : ''}">
              <td><code style="font-size:11px;">${escapeHtml(r.record_id)}</code></td>
              ${kind === 'tombstone' ? `<td>${escapeHtml(r.type)}</td>` : ''}
              <td>${r.version}</td>
              <td>${r.seq}</td>
              <td>${r.iv && r.data
                ? `<span class="text-success" title="iv: ${escapeHtml(r.iv?.slice(0,12))}…">✅ ${formatBytes((r.data?.length || 0))}</span>`
                : '<span class="text-muted">—</span>'
              }</td>
              <td>${r.updated_at ? new Date(r.updated_at).toLocaleString('zh-CN') : '-'}</td>
            </tr>
          `).join('')}
        </tbody>
      </table>
    </div>
  `;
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
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${adminToken}` },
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
  if (apiUrl !== undefined) {
    API_URL = apiUrl;
    localStorage.setItem('apiUrl', apiUrl);
    showToast('设置已保存', 'success');
  }
}

// ── API 请求封装（带 Bearer Token + 401 自动跳回登录）────────

async function fetchAPI(endpoint, method = 'GET', body = undefined) {
  const headers = { 'Content-Type': 'application/json' };
  if (adminToken) headers['Authorization'] = `Bearer ${adminToken}`;

  const opts = { method, headers };
  if (body !== undefined) opts.body = JSON.stringify(body);

  const response = await fetch(`${API_URL}${endpoint}`, opts);

  if (response.status === 401) {
    adminToken = '';
    localStorage.removeItem('adminToken');
    mainApp.style.display = 'none';
    loginPage.style.display = 'flex';
    showLoginScreen();
    showToast('登录已过期，请重新登录', 'warning');
    throw new Error('Unauthorized');
  }
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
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
  if (allUsers.length === 0) await loadUsers();
  const select = document.getElementById('decryptUsername');
  select.innerHTML = '<option value="">-- 选择用户 --</option>' +
    allUsers.map(u => {
      const rec = allRecordStats.find(r => r.username === u.username);
      const hasVault = allVaults.some(v => v.username === u.username && v.data);
      const tag = rec ? `[Records ${rec.total}条]` : hasVault ? '[Vault]' : '[无数据]';
      return `<option value="${u.username}">${u.username} ${tag}</option>`;
    }).join('');
  document.getElementById('decryptDataSourceBadge').innerHTML = '';
}

// 用户切换时更新数据源徽章
function onDecryptUserChange() {
  const username = document.getElementById('decryptUsername').value;
  const badge = document.getElementById('decryptDataSourceBadge');
  if (!username) { badge.innerHTML = ''; return; }

  const rec = allRecordStats.find(r => r.username === username);
  const vault = allVaults.find(v => v.username === username && v.data);

  const parts = [];
  if (rec)   parts.push(`<span class="badge bg-success me-1">✅ Records ${rec.total} 条</span>`);
  if (vault) parts.push(`<span class="badge bg-secondary">📦 Vault</span>`);
  if (!rec && !vault) parts.push(`<span class="badge bg-danger">无可用数据</span>`);
  badge.innerHTML = parts.join('');
}

// 解密后的数据缓存
let decryptedDataCache = null;

// 解密用户数据（自动选择最新数据源）
async function decryptUserData() {
  const username = document.getElementById('decryptUsername').value;
  const password = document.getElementById('decryptPassword').value;
  const source   = document.getElementById('decryptSource').value;

  if (!username) { showToast('请选择用户', 'warning'); return; }
  if (!password) { showToast('请输入用户密码', 'warning'); return; }

  const user = allUsers.find(u => u.username === username);
  if (!user?.salt) { showToast('找不到用户或用户没有 salt', 'warning'); return; }

  showLoading();
  try {
    const recStat = allRecordStats.find(r => r.username === username);
    const vault   = allVaults.find(v => v.username === username);

    const preferRecords = source === 'records' || (source === 'auto' && !!recStat);
    const preferVault   = source === 'vault'   || (source === 'auto' && !recStat);

    let decrypted, dataSourceLabel;

    if (preferRecords && recStat) {
      const recs = await fetchAPI(`/api/admin/records/${encodeURIComponent(username)}`);
      decrypted = await decryptFromRecords(recs, user.salt, password);
      const lastSync = recStat.last_updated ? new Date(recStat.last_updated).toLocaleString('zh-CN') : '-';
      dataSourceLabel = `Records（${recs.filter(r => !r.deleted).length} 条有效记录，最后同步 ${lastSync}）`;
    } else if (preferVault && vault?.data && vault?.iv) {
      decrypted = await decryptVaultData({ iv: vault.iv, data: vault.data }, user.salt, password);
      const updated = vault.updatedAt ? new Date(vault.updatedAt).toLocaleString('zh-CN') : '-';
      dataSourceLabel = `旧 Vault（最后更新 ${updated}）`;
    } else {
      showToast('该用户没有可解密的数据', 'warning');
      hideLoading();
      return;
    }

    decryptedDataCache = decrypted;
    displayDecryptedData(decrypted, dataSourceLabel);
    showToast('解密成功', 'success');
  } catch (error) {
    console.error('Decrypt error:', error);
    showToast('解密失败: 密码错误或数据损坏', 'danger');
    document.getElementById('decryptResult').innerHTML =
      `<div class="alert alert-danger"><i class="bi bi-exclamation-triangle me-2"></i>解密失败: ${error.message}</div>`;
    document.getElementById('decryptStats').style.display = 'none';
  }
  hideLoading();
}

// ── 从 Records 解密并重建完整数据集 ──────────────────────────
async function decryptFromRecords(recs, saltBase64, password) {
  const key = await deriveKey(saltBase64, password);
  const accounts = [], transactions = [];
  let expenseCategories = [], incomeCategories = [], accountColors = [];

  for (const rec of recs) {
    if (rec.deleted || !rec.iv || !rec.data) continue;
    const obj = await decryptWithKey({ iv: rec.iv, data: rec.data }, key);
    if (rec.type === 'account')     accounts.push(obj);
    else if (rec.type === 'transaction') transactions.push(obj);
    else if (rec.type === 'meta') {
      if (obj.expenseCategories) expenseCategories = obj.expenseCategories;
      if (obj.incomeCategories)  incomeCategories  = obj.incomeCategories;
      if (obj.accountColors)     accountColors     = obj.accountColors;
    }
  }
  transactions.sort((a, b) => new Date(b.date) - new Date(a.date));
  return { accounts, transactions, expenseCategories, incomeCategories, accountColors };
}

// ── AES-CBC 共享解密原语 ──────────────────────────────────────
async function deriveKey(saltBase64, password) {
  const salt = base64ToArrayBuffer(saltBase64);
  const km = await crypto.subtle.importKey(
    'raw', new TextEncoder().encode(password), 'PBKDF2', false, ['deriveKey']
  );
  return crypto.subtle.deriveKey(
    { name: 'PBKDF2', salt, iterations: 1000, hash: 'SHA-256' },
    km,
    { name: 'AES-CBC', length: 256 },
    false, ['decrypt']
  );
}

async function decryptWithKey({ iv: ivB64, data: dataB64 }, key) {
  const iv   = base64ToArrayBuffer(ivB64);
  const ciph = base64ToArrayBuffer(dataB64);
  const buf  = await crypto.subtle.decrypt({ name: 'AES-CBC', iv: new Uint8Array(iv) }, key, ciph);
  return JSON.parse(new TextDecoder().decode(buf));
}

// 旧 vault 整包解密（用新原语重写）
async function decryptVaultData(encryptedObj, saltBase64, password) {
  const key = await deriveKey(saltBase64, password);
  return decryptWithKey(encryptedObj, key);
}

// Base64 转 ArrayBuffer
function base64ToArrayBuffer(base64) {
  const bin = atob(base64);
  const bytes = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
  return bytes.buffer;
}

// 显示解密后的数据
function displayDecryptedData(data, dataSourceLabel = '') {
  const resultDiv = document.getElementById('decryptResult');
  const formattedJson = JSON.stringify(data, null, 2);

  const sourceHtml = dataSourceLabel
    ? `<div class="alert alert-info py-2 mb-3 small"><i class="bi bi-database me-1"></i><strong>数据源：</strong>${escapeHtml(dataSourceLabel)}</div>`
    : '';

  resultDiv.innerHTML = `
    ${sourceHtml}
    <ul class="nav nav-tabs mb-3" role="tablist">
      <li class="nav-item"><button class="nav-link active" data-bs-toggle="tab" data-bs-target="#tabOverview">概览</button></li>
      <li class="nav-item"><button class="nav-link" data-bs-toggle="tab" data-bs-target="#tabAccounts">账户</button></li>
      <li class="nav-item"><button class="nav-link" data-bs-toggle="tab" data-bs-target="#tabTransactions">交易</button></li>
      <li class="nav-item"><button class="nav-link" data-bs-toggle="tab" data-bs-target="#tabRaw">原始数据</button></li>
    </ul>
    <div class="tab-content">
      <div class="tab-pane fade show active" id="tabOverview">${renderOverview(data)}</div>
      <div class="tab-pane fade" id="tabAccounts">${renderAccounts(data.accounts || [])}</div>
      <div class="tab-pane fade" id="tabTransactions">${renderTransactions(data.transactions || [])}</div>
      <div class="tab-pane fade" id="tabRaw">
        <pre class="bg-light p-3" style="max-height:500px;overflow:auto;font-size:12px;">${escapeHtml(formattedJson)}</pre>
      </div>
    </div>
  `;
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
          <div class="text-muted small">Vault 数（旧）</div>
        </div>
      </div>
      <div class="col-sm-6 col-lg-3">
        <div class="p-3 bg-light rounded text-center">
          <div class="h3 text-warning mb-1">${info.records ?? '-'}</div>
          <div class="text-muted small">Records 总数</div>
        </div>
      </div>
      <div class="col-sm-6 col-lg-3">
        <div class="p-3 bg-light rounded text-center">
          <div class="h3 text-info mb-1">${info.syncUsers ?? '-'} / ${info.users}</div>
          <div class="text-muted small">已迁移用户</div>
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
async function downloadDump() {
  showLoading();
  try {
    const headers = { 'Content-Type': 'application/json' };
    if (adminToken) headers['Authorization'] = `Bearer ${adminToken}`;
    const res = await fetch(`${API_URL}/api/admin/db/dump`, { headers });
    if (res.status === 401) { showToast('登录已过期', 'warning'); hideLoading(); return; }
    const blob = await res.blob();
    const url = URL.createObjectURL(blob);
    const a = document.createElement('a');
    a.href = url;
    a.download = `moneyflow-dump-${new Date().toISOString().slice(0,10)}.json`;
    a.click();
    URL.revokeObjectURL(url);
    showToast('备份下载已开始', 'success');
  } catch (e) { showToast('下载失败: ' + e.message, 'danger'); }
  hideLoading();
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
      headers: { 'Content-Type': 'application/json', 'Authorization': `Bearer ${adminToken}` },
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


// HTML 转义
function escapeHtml(text) {
  if (!text) return '';
  const div = document.createElement('div');
  div.textContent = text;
  return div.innerHTML;
}
