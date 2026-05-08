import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/app_provider.dart';
import '../services/pin_service.dart';
import '../services/biometric_service.dart';
import '../services/update_service.dart';
import '../utils/amount_formatter.dart';
import '../theme/app_theme.dart';
import 'backup_screen.dart';
import 'pin_screen.dart';
import 'settings_screen.dart';
import 'auth_screen.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  bool _pinEnabled = false;
  bool _biometricEnabled = false;
  bool _biometricAvailable = false;
  String _currentVersion = '';
  UpdateInfo? _updateInfo;
  bool _checkingUpdate = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _loadVersionInfo();
  }

  Future<void> _loadSettings() async {
    final pinEnabled = await PinService.isPinEnabled();
    final biometricEnabled = await PinService.isBiometricEnabled();
    final biometricAvailable = await BiometricService.canCheckBiometrics();

    if (mounted) {
      setState(() {
        _pinEnabled = pinEnabled;
        _biometricEnabled = biometricEnabled;
        _biometricAvailable = biometricAvailable;
      });
    }
  }

  Future<void> _loadVersionInfo() async {
    final version = await UpdateService.getCurrentVersion();
    if (mounted) {
      setState(() => _currentVersion = version);
    }
    // 自动检查更新
    _checkForUpdate();
  }

  Future<void> _checkForUpdate() async {
    if (_checkingUpdate) return;

    setState(() => _checkingUpdate = true);

    try {
      final updateInfo = await UpdateService.checkForUpdate();
      if (mounted) {
        setState(() {
          _updateInfo = updateInfo;
          _checkingUpdate = false;
        });

        // 如果有更新，显示提示
        if (updateInfo != null) {
          _showUpdateDialog(updateInfo);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _checkingUpdate = false);
      }
    }
  }

  void _showUpdateDialog(UpdateInfo info) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.system_update, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            const Text('发现新版本'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('最新版本: ${info.version}'),
            Text('当前版本: $_currentVersion'),
            if (info.releaseNotes != null && info.releaseNotes!.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('更新内容:',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Container(
                constraints: const BoxConstraints(maxHeight: 150),
                child: SingleChildScrollView(
                  child: Text(info.releaseNotes!,
                      style: const TextStyle(fontSize: 13)),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('稍后'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _openDownloadUrl(info);
            },
            child: const Text('立即更新'),
          ),
        ],
      ),
    );
  }

  Future<void> _openDownloadUrl(UpdateInfo info) async {
    final url = info.downloadUrl ?? info.releaseUrl;
    if (url != null) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('无法打开下载链接')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final totalBalance = provider.totalLedgerBalance;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 总净资产卡片
        _buildTotalAssetsCard(totalBalance, isDark),
        const SizedBox(height: 24),

        // 安全设置
        _buildSectionTitle('安全设置', isDark),
        const SizedBox(height: 12),
        _buildSecuritySettings(isDark),
        const SizedBox(height: 24),

        // 功能列表
        _buildSectionTitle('数据管理', isDark),
        const SizedBox(height: 12),
        _buildMenuItem(
          context,
          icon: Icons.backup,
          title: '备份与恢复',
          subtitle: '导出或导入您的数据',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BackupScreen()),
          ),
          isDark: isDark,
        ),
        const SizedBox(height: 24),

        // 个性化设置
        _buildSectionTitle('个性化', isDark),
        const SizedBox(height: 12),
        _buildMenuItem(
          context,
          icon: Icons.tune,
          title: '自定义设置',
          subtitle: '管理收支类别和账户颜色',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()),
          ),
          isDark: isDark,
        ),
        const SizedBox(height: 24),

        // 关于
        _buildSectionTitle('关于', isDark),
        const SizedBox(height: 12),
        _buildVersionCard(isDark),
        const SizedBox(height: 24),

        // 退出登录
        _buildLogoutButton(isDark),
      ],
    );
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('退出登录'),
        content: const Text('确定要退出登录吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style:
                ElevatedButton.styleFrom(backgroundColor: AppColors.dangerRed),
            child: const Text('退出'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<AppProvider>().logout();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
          (route) => false,
        );
      }
    }
  }

  Widget _buildLogoutButton(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.dangerRed.withOpacity(isDark ? 0.15 : 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.dangerRed.withOpacity(0.3)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _handleLogout,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.logout, color: AppColors.dangerRed, size: 20),
                const SizedBox(width: 8),
                const Text(
                  '退出登录',
                  style: TextStyle(
                    color: AppColors.dangerRed,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSecuritySettings(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1e201e) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor),
      ),
      child: Column(
        children: [
          // PIN 码开关
          _buildSwitchItem(
            icon: Icons.pin,
            title: 'PIN 码锁定',
            subtitle: _pinEnabled ? '已启用' : '未启用',
            value: _pinEnabled,
            onChanged: (value) => _handlePinToggle(value),
            isDark: isDark,
          ),
          if (_pinEnabled) ...[
            Divider(
                height: 1,
                color: isDark ? const Color(0xFF2a2c2a) : Colors.grey.shade200),
            // 修改 PIN
            _buildActionItem(
              icon: Icons.edit,
              title: '修改 PIN 码',
              onTap: () => _showChangePinScreen(),
              isDark: isDark,
            ),
            // 生物识别（仅在支持时显示）
            if (_biometricAvailable && PinService.isBiometricSupported) ...[
              Divider(
                  height: 1,
                  color:
                      isDark ? const Color(0xFF2a2c2a) : Colors.grey.shade200),
              _buildSwitchItem(
                icon: Icons.fingerprint,
                title: '生物识别',
                subtitle: _biometricEnabled ? '已启用' : '未启用',
                value: _biometricEnabled,
                onChanged: (value) => _handleBiometricToggle(value),
                isDark: isDark,
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _handlePinToggle(bool value) async {
    if (value) {
      // 启用 PIN - 显示设置界面
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => PinScreen(
            mode: PinScreenMode.setup,
            onSuccess: () => Navigator.pop(context, true),
            onCancel: () => Navigator.pop(context, false),
          ),
        ),
      );
      if (result == true) {
        await _loadSettings();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PIN 码已设置')),
          );
        }
      }
    } else {
      // 禁用 PIN - 先验证
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => PinScreen(
            mode: PinScreenMode.verify,
            onSuccess: () => Navigator.pop(context, true),
            onCancel: () => Navigator.pop(context, false),
          ),
        ),
      );
      if (result == true) {
        await PinService.clearPin();
        await _loadSettings();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('PIN 码已关闭')),
          );
        }
      }
    }
  }

  Future<void> _handleBiometricToggle(bool value) async {
    if (value) {
      // 开启前先检测设备是否支持
      final isSupported = await BiometricService.isDeviceSupported();
      final canCheck = await BiometricService.canCheckBiometrics();
      final availableBiometrics =
          await BiometricService.getAvailableBiometrics();

      if (!isSupported || !canCheck || availableBiometrics.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('当前设备不支持生物识别或未设置生物识别'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // 尝试进行一次生物识别验证
      final authenticated = await BiometricService.authenticate(
        reason: '验证以启用生物识别登录',
      );

      if (!authenticated) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('生物识别验证失败'),
              backgroundColor: AppColors.dangerRed,
            ),
          );
        }
        return;
      }
    }

    await PinService.setBiometricEnabled(value);
    await _loadSettings();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(value ? '生物识别已启用' : '生物识别已关闭')),
      );
    }
  }

  Future<void> _showChangePinScreen() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PinScreen(
          mode: PinScreenMode.change,
          onSuccess: () => Navigator.pop(context, true),
          onCancel: () => Navigator.pop(context, false),
        ),
      ),
    );
    if (result == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN 码已修改')),
      );
    }
  }

  Widget _buildSwitchItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.blue, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: isDark ? Colors.white : Colors.black,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Colors.orange, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
            ),
            Icon(
              Icons.chevron_right,
              color: isDark ? Colors.grey.shade600 : Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalAssetsCard(double totalBalance, bool isDark) {
    final theme = Theme.of(context);
    final isPositive = totalBalance >= 0;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPositive
              ? [
                  theme.colorScheme.primary,
                  theme.colorScheme.primary.withOpacity(0.7)
                ]
              : [Colors.orange.shade600, Colors.orange.shade800],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isPositive ? theme.colorScheme.primary : Colors.orange)
                .withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.account_balance,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '总净资产',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white70,
                      ),
                    ),
                    Text(
                      '计入总账账户余额总和',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white54,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            formatAmount(context, totalBalance),
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: isDark ? Colors.grey.shade400 : Colors.grey.shade600,
      ),
    );
  }

  Widget _buildVersionCard(bool isDark) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1e201e) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor),
      ),
      child: Column(
        children: [
          // 版本信息
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.purple.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.info_outline,
                      color: Colors.purple, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'MoneyFlow',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '版本 $_currentVersion · ${UpdateService.getPlatformName()}',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_updateInfo != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.dangerRed,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '有更新',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
          ),
          Divider(
              height: 1,
              color: isDark ? const Color(0xFF2a2c2a) : Colors.grey.shade200),
          // 检查更新按钮
          InkWell(
            onTap: _checkingUpdate
                ? null
                : () async {
                    setState(() => _checkingUpdate = true);
                    final info = await UpdateService.checkForUpdate();
                    if (mounted) {
                      setState(() {
                        _updateInfo = info;
                        _checkingUpdate = false;
                      });
                      if (info != null) {
                        _showUpdateDialog(info);
                      } else {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('已是最新版本')),
                        );
                      }
                    }
                  },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: _checkingUpdate
                        ? SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                  theme.colorScheme.primary),
                            ),
                          )
                        : Icon(Icons.system_update,
                            color: theme.colorScheme.primary, size: 24),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      _checkingUpdate ? '正在检查...' : '检查更新',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                  ),
                  if (_updateInfo != null)
                    Text(
                      '新版本 ${_updateInfo!.version}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    )
                  else
                    Icon(
                      Icons.chevron_right,
                      color:
                          isDark ? Colors.grey.shade600 : Colors.grey.shade400,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1e201e) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: Colors.blue,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : Colors.black,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? Colors.grey.shade400
                              : Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: isDark ? Colors.grey.shade600 : Colors.grey.shade400,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
