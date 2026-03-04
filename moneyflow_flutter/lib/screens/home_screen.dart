import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../utils/responsive.dart';
import '../services/database_service.dart';
import 'dashboard_screen.dart';
import 'accounts_screen.dart';
import 'transactions_screen.dart';
import 'system_ledger_screen.dart';
import 'more_screen.dart';
import 'auth_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  bool _isSyncing = false;

  final List<_NavItem> _navItems = const [
    _NavItem(icon: Icons.dashboard, label: '仪表盘'),
    _NavItem(icon: Icons.account_balance_wallet, label: '账户'),
    _NavItem(icon: Icons.receipt_long, label: '交易'),
    _NavItem(icon: Icons.book, label: '系统账本'),
    _NavItem(icon: Icons.more_horiz, label: '更多'),
  ];

  final List<Widget> _screens = const [
    DashboardScreen(),
    AccountsScreen(),
    TransactionsScreen(),
    SystemLedgerScreen(),
    MoreScreen(),
  ];

  void _handleLogout() async {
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('退出'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<AppProvider>().logout();
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
      }
    }
  }

  Future<void> _handleSync() async {
    if (_isSyncing || DatabaseService.isMock) return;
    
    setState(() => _isSyncing = true);
    
    try {
      await context.read<AppProvider>().syncData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('同步完成'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('同步失败: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSyncing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final isDesktop = Responsive.isDesktop(context);
    final isTablet = Responsive.isTablet(context);

    return Scaffold(
      body: Row(
        children: [
          // 侧边栏导航（平板和桌面）
          if (isDesktop || isTablet)
            _buildSideNav(provider, isDesktop),
          
          // 主内容区域
          Expanded(
            child: Column(
              children: [
                // 顶部栏（仅在桌面/平板显示）
                if (isDesktop || isTablet)
                  _buildTopBar(provider),
                
                // 内容区域
                Expanded(
                  child: Center(
                    child: Container(
                      constraints: BoxConstraints(
                        maxWidth: Responsive.getMaxWidth(context),
                      ),
                      child: _screens[_selectedIndex],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      
      // 底部导航栏（仅手机）
      bottomNavigationBar: Responsive.isMobile(context)
          ? _buildBottomNav()
          : null,
      
      // 顶部应用栏（仅手机）
      appBar: Responsive.isMobile(context)
          ? _buildMobileAppBar(provider)
          : null,
    );
  }

  // 侧边栏导航
  Widget _buildSideNav(AppProvider provider, bool isDesktop) {
    return Container(
      width: isDesktop ? 280 : 80,
      decoration: BoxDecoration(
        color: const Color(0xFF0a0c10),
        border: Border(
          right: BorderSide(
            color: Colors.white.withOpacity(0.1),
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Logo 区域
          Container(
            padding: EdgeInsets.all(isDesktop ? 24 : 12),
            child: isDesktop
                ? Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF60A5FA), Color(0xFF818CF8)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'MoneyFlow',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '智能收支管家',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Center(
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF60A5FA), Color(0xFF818CF8)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.account_balance_wallet,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                  ),
          ),
          
          const Divider(color: Colors.white12, height: 1),
          
          // 导航项
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _navItems.length,
              itemBuilder: (context, index) {
                final item = _navItems[index];
                final isSelected = _selectedIndex == index;
                
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isDesktop ? 12 : 8,
                    vertical: 4,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => setState(() => _selectedIndex = index),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isDesktop ? 16 : 12,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF2563EB).withOpacity(0.15)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF2563EB)
                                : Colors.transparent,
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              color: isSelected
                                  ? const Color(0xFF60A5FA)
                                  : Colors.white54,
                              size: 24,
                            ),
                            if (isDesktop) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.white70,
                                    fontSize: 15,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          const Divider(color: Colors.white12, height: 1),
          
          // 用户信息
          Padding(
            padding: EdgeInsets.all(isDesktop ? 16 : 12),
            child: Column(
              children: [
                if (isDesktop && provider.currentUser != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: provider.currentUser!.username == 'local_user'
                                ? Colors.amber
                                : const Color(0xFF60A5FA),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: provider.currentUser!.username == 'local_user'
                                ? const Icon(Icons.smartphone, color: Colors.white, size: 18)
                                : Text(
                                    provider.currentUser!.username[0].toUpperCase(),
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                provider.currentUser!.username == 'local_user'
                                    ? '本地'
                                    : provider.currentUser!.username,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                provider.currentUser!.username == 'local_user'
                                    ? '本地模式'
                                    : '已登录',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.5),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 顶部栏（桌面/平板）
  Widget _buildTopBar(AppProvider provider) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey.shade900 : Colors.white,
            border: Border(
              bottom: BorderSide(
                color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
                width: 1,
              ),
            ),
          ),
          child: Row(
            children: [
              Text(
                _navItems[_selectedIndex].label,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : const Color(0xFF0a0c10),
                ),
              ),
              const Spacer(),
              // 隐藏金额开关
              Tooltip(
                message: provider.hideAmounts ? '显示金额' : '隐藏金额',
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => provider.toggleHideAmounts(),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: provider.hideAmounts
                            ? Colors.purple.withOpacity(isDark ? 0.2 : 0.1)
                            : Colors.grey.withOpacity(isDark ? 0.2 : 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        provider.hideAmounts ? Icons.visibility_off : Icons.visibility,
                        size: 18,
                        color: provider.hideAmounts
                            ? Colors.purple.shade700
                            : (isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // 手动同步按钮（仅服务器模式显示）
              if (!DatabaseService.isMock) ...[
                Tooltip(
                  message: '手动同步',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _isSyncing ? null : _handleSync,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(isDark ? 0.2 : 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _isSyncing
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                                ),
                              )
                            : Icon(
                                Icons.sync,
                                size: 18,
                                color: Colors.blue.shade700,
                              ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              // 状态指示器 - 简化为图标
              Tooltip(
                message: provider.dbStatus == 'connected'
                    ? (DatabaseService.isMock ? '本地模式' : '服务器模式 - 已连接')
                    : provider.dbStatus == 'error'
                        ? '连接错误'
                        : '同步中',
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: provider.dbStatus == 'connected'
                        ? (DatabaseService.isMock 
                            ? Colors.amber.withOpacity(isDark ? 0.2 : 0.1)
                            : Colors.green.withOpacity(isDark ? 0.2 : 0.1))
                        : provider.dbStatus == 'error'
                            ? Colors.red.withOpacity(isDark ? 0.2 : 0.1)
                            : Colors.amber.withOpacity(isDark ? 0.2 : 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    provider.dbStatus == 'connected'
                        ? (DatabaseService.isMock ? Icons.smartphone : Icons.cloud_done)
                        : provider.dbStatus == 'error'
                            ? Icons.cloud_off
                            : Icons.cloud_sync,
                    size: 18,
                    color: provider.dbStatus == 'connected'
                        ? (DatabaseService.isMock 
                            ? Colors.amber.shade700
                            : Colors.green.shade700)
                        : provider.dbStatus == 'error'
                            ? Colors.red.shade700
                            : Colors.amber.shade700,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // 底部导航栏（手机）
  Widget _buildBottomNav() {
    return NavigationBar(
      selectedIndex: _selectedIndex,
      onDestinationSelected: (index) {
        setState(() => _selectedIndex = index);
      },
      destinations: _navItems
          .map((item) => NavigationDestination(
                icon: Icon(item.icon),
                label: item.label,
              ))
          .toList(),
    );
  }

  // 手机顶部应用栏
  AppBar _buildMobileAppBar(AppProvider provider) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLocalUser = provider.currentUser?.username == 'local_user';
    
    return AppBar(
      titleSpacing: 8,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 用图标代替文字标题
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF60A5FA), Color(0xFF818CF8)],
              ),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.account_balance_wallet,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          if (provider.currentUser != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isLocalUser 
                    ? Colors.amber.shade50 
                    : Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                isLocalUser ? '本地' : provider.currentUser!.username,
                style: TextStyle(
                  fontSize: 12,
                  color: isLocalUser 
                      ? Colors.amber.shade700 
                      : Colors.blue.shade700,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      actions: [
        // 隐藏金额开关
        IconButton(
          icon: Icon(
            provider.hideAmounts ? Icons.visibility_off : Icons.visibility,
            color: provider.hideAmounts ? Colors.purple : null,
          ),
          tooltip: provider.hideAmounts ? '显示金额' : '隐藏金额',
          onPressed: () => provider.toggleHideAmounts(),
        ),
        // 手动同步按钮（仅服务器模式显示）
        if (!DatabaseService.isMock)
          IconButton(
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                    ),
                  )
                : const Icon(Icons.sync),
            tooltip: '手动同步',
            onPressed: _isSyncing ? null : _handleSync,
          ),
        // 状态指示器图标
        Tooltip(
          message: provider.dbStatus == 'connected'
              ? (DatabaseService.isMock ? '本地模式' : '服务器模式 - 已连接')
              : provider.dbStatus == 'error'
                  ? '连接错误'
                  : '同步中',
          child: Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: provider.dbStatus == 'connected'
                  ? (DatabaseService.isMock 
                      ? Colors.amber.withOpacity(isDark ? 0.2 : 0.1)
                      : Colors.green.withOpacity(isDark ? 0.2 : 0.1))
                  : provider.dbStatus == 'error'
                      ? Colors.red.withOpacity(isDark ? 0.2 : 0.1)
                      : Colors.amber.withOpacity(isDark ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              provider.dbStatus == 'connected'
                  ? (DatabaseService.isMock ? Icons.smartphone : Icons.cloud_done)
                  : provider.dbStatus == 'error'
                      ? Icons.cloud_off
                      : Icons.cloud_sync,
              size: 18,
              color: provider.dbStatus == 'connected'
                  ? (DatabaseService.isMock 
                      ? Colors.amber.shade700
                      : Colors.green.shade700)
                  : provider.dbStatus == 'error'
                      ? Colors.red.shade700
                      : Colors.amber.shade700,
            ),
          ),
        ),
      ],
    );
  }
}

class _NavItem {
  final IconData icon;
  final String label;

  const _NavItem({required this.icon, required this.label});
}
