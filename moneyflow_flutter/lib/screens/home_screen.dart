import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../utils/responsive.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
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

  final List<Widget> _screens = [
    const DashboardScreen(),
    const AccountsScreen(),
    const TransactionsScreen(),
    const SystemLedgerScreen(),
    const MoreScreen(),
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
          if (isDesktop || isTablet) _buildSideNav(provider, isDesktop),

          // 主内容区域
          Expanded(
            child: Column(
              children: [
                // 顶部栏（仅在桌面/平板显示）
                if (isDesktop || isTablet) _buildTopBar(provider),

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
      bottomNavigationBar:
          Responsive.isMobile(context) ? _buildBottomNav() : null,

      // 顶部应用栏（仅手机）
      appBar:
          Responsive.isMobile(context) ? _buildMobileAppBar(provider) : null,
    );
  }

  // 侧边栏导航
  Widget _buildSideNav(AppProvider provider, bool isDesktop) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final onPrimaryColor = theme.colorScheme.onPrimary;

    return Container(
      width: isDesktop ? 280 : 80,
      decoration: BoxDecoration(
        color: isDark
            ? theme.colorScheme.surface
            : const Color(
                0xFF0e0f0c), // Keep dark side nav even in light mode for consistency
        border: Border(
          right: BorderSide(
              color: isDark ? theme.dividerColor : const Color(0xFF2a2c2a),
              width: 1),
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
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.account_balance_wallet,
                          color: onPrimaryColor,
                          size: 22,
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
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                fontFamily: 'Inter',
                              ),
                            ),
                            Text(
                              '智能收支管家',
                              style: TextStyle(
                                color: Color(0xFF868685),
                                fontSize: 11,
                                fontFamily: 'Inter',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Center(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: primaryColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet,
                        color: onPrimaryColor,
                        size: 22,
                      ),
                    ),
                  ),
          ),

          const Divider(color: Color(0xFF2a2c2a), height: 1),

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
                    vertical: 3,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => setState(() => _selectedIndex = index),
                      borderRadius: BorderRadius.circular(10),
                      hoverColor: Colors.white.withOpacity(0.05),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: isDesktop ? 14 : 10,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withOpacity(0.1)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: Border(
                            left: BorderSide(
                              color: isSelected
                                  ? primaryColor
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              item.icon,
                              color: isSelected
                                  ? primaryColor
                                  : const Color(0xFF868685),
                              size: 22,
                            ),
                            if (isDesktop) ...[
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    color: isSelected
                                        ? Colors.white
                                        : const Color(0xFFAAAAAA),
                                    fontSize: 14,
                                    fontWeight: isSelected
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    fontFamily: 'Inter',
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

          const Divider(color: Color(0xFF2a2c2a), height: 1),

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
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF2a2c2a)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color:
                                provider.currentUser!.username == 'local_user'
                                    ? const Color(0xFFFFD11A)
                                    : primaryColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child:
                                provider.currentUser!.username == 'local_user'
                                    ? const Icon(Icons.smartphone,
                                        color: Color(0xFF0e0f0c), size: 16)
                                    : Text(
                                        provider.currentUser!.username[0]
                                            .toUpperCase(),
                                        style: TextStyle(
                                          color: onPrimaryColor,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          fontFamily: 'Inter',
                                        ),
                                      ),
                          ),
                        ),
                        const SizedBox(width: 10),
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
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  fontFamily: 'Inter',
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const Text(
                                '已登录',
                                style: TextStyle(
                                  color: Color(0xFF868685),
                                  fontSize: 11,
                                  fontFamily: 'Inter',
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
        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;
        final primaryColor = theme.colorScheme.primary;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: BoxDecoration(
            color: theme.scaffoldBackgroundColor,
            border: Border(
              bottom: BorderSide(color: theme.dividerColor, width: 1),
            ),
          ),
          child: Row(
            children: [
              Text(
                _navItems[_selectedIndex].label,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                  fontFamily: 'Inter',
                ),
              ),
              const Spacer(),
              // 隐藏金额开关
              Tooltip(
                message: provider.hideAmounts ? '显示金额' : '隐藏金额',
                child: _buildIconButton(
                  icon: provider.hideAmounts
                      ? Icons.visibility_off
                      : Icons.visibility,
                  color: provider.hideAmounts
                      ? primaryColor
                      : theme.colorScheme.onSurface.withOpacity(0.4),
                  bgColor: provider.hideAmounts
                      ? primaryColor.withOpacity(0.1)
                      : theme.colorScheme.surfaceContainerHighest,
                  onTap: () => provider.toggleHideAmounts(),
                ),
              ),
              const SizedBox(width: 8),
              // 手动同步按钮
              if (!DatabaseService.isMock) ...[
                Tooltip(
                  message: '手动同步',
                  child: _buildIconButton(
                    icon: Icons.sync,
                    color: AppColors.positiveGreen,
                    bgColor: Colors.green.withOpacity(0.1),
                    onTap: _isSyncing ? null : _handleSync,
                    isLoading: _isSyncing,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              // 状态指示器
              Tooltip(
                message: provider.dbStatus == 'connected'
                    ? (DatabaseService.isMock ? '本地模式' : '服务器模式 - 已连接')
                    : provider.dbStatus == 'error'
                        ? '连接错误'
                        : provider.dbStatus == 'conflict'
                            ? '远端数据已更新，请先手动同步'
                            : '同步中',
                child: _buildIconButton(
                  icon: provider.dbStatus == 'connected'
                      ? (DatabaseService.isMock
                          ? Icons.smartphone
                          : Icons.cloud_done)
                      : provider.dbStatus == 'error'
                          ? Icons.cloud_off
                          : provider.dbStatus == 'conflict'
                              ? Icons.sync_problem
                              : Icons.cloud_sync,
                  color: provider.dbStatus == 'connected'
                      ? (DatabaseService.isMock
                          ? AppColors.warningYellow
                          : AppColors.positiveGreen)
                      : provider.dbStatus == 'error'
                          ? AppColors.dangerRed
                          : provider.dbStatus == 'conflict'
                              ? AppColors.warningYellow
                              : AppColors.warningYellow,
                  bgColor: provider.dbStatus == 'connected'
                      ? (DatabaseService.isMock
                          ? Colors.amber.withOpacity(0.1)
                          : Colors.green.withOpacity(0.1))
                      : provider.dbStatus == 'error'
                          ? Colors.red.withOpacity(0.1)
                          : provider.dbStatus == 'conflict'
                              ? Colors.amber.withOpacity(0.1)
                              : Colors.amber.withOpacity(0.1),
                  onTap: null,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required Color color,
    required Color bgColor,
    VoidCallback? onTap,
    bool isLoading = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(9999),
        ),
        child: isLoading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              )
            : Icon(icon, size: 18, color: color),
      ),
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
                selectedIcon: Icon(item.icon, color: AppColors.darkGreen),
                label: item.label,
              ))
          .toList(),
    );
  }

  // 手机顶部应用栏
  AppBar _buildMobileAppBar(AppProvider provider) {
    final isLocalUser = provider.currentUser?.username == 'local_user';

    return AppBar(
      titleSpacing: 12,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.wiseGreen,
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              Icons.account_balance_wallet,
              color: AppColors.darkGreen,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          if (provider.currentUser != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color:
                    isLocalUser ? const Color(0xFFFFF8E1) : AppColors.lightMint,
                borderRadius: BorderRadius.circular(9999),
                border: Border.all(
                  color: isLocalUser
                      ? AppColors.warningYellow
                      : AppColors.wiseGreen,
                  width: 1,
                ),
              ),
              child: Text(
                isLocalUser ? '本地' : provider.currentUser!.username,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color:
                      isLocalUser ? AppColors.darkGreen : AppColors.darkGreen,
                  fontFamily: 'Inter',
                ),
              ),
            ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
            provider.hideAmounts ? Icons.visibility_off : Icons.visibility,
            size: 20,
            color: provider.hideAmounts ? AppColors.wiseGreen : AppColors.gray,
          ),
          tooltip: provider.hideAmounts ? '显示金额' : '隐藏金额',
          onPressed: () => provider.toggleHideAmounts(),
        ),
        if (!DatabaseService.isMock)
          IconButton(
            icon: _isSyncing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.wiseGreen),
                    ),
                  )
                : const Icon(Icons.sync,
                    size: 20, color: AppColors.positiveGreen),
            tooltip: '手动同步',
            onPressed: _isSyncing ? null : _handleSync,
          ),
        Tooltip(
          message: provider.dbStatus == 'connected'
              ? (DatabaseService.isMock ? '本地模式' : '已连接')
              : provider.dbStatus == 'error'
                  ? '连接错误'
                  : provider.dbStatus == 'conflict'
                      ? '远端数据已更新，请先手动同步'
                      : '同步中',
          child: Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: provider.dbStatus == 'connected'
                  ? (DatabaseService.isMock
                      ? const Color(0xFFFFF8E1)
                      : AppColors.lightMint)
                  : provider.dbStatus == 'error'
                      ? const Color(0xFFFFEBEE)
                      : provider.dbStatus == 'conflict'
                          ? const Color(0xFFFFF8E1)
                          : const Color(0xFFFFF8E1),
              borderRadius: BorderRadius.circular(9999),
            ),
            child: Icon(
              provider.dbStatus == 'connected'
                  ? (DatabaseService.isMock
                      ? Icons.smartphone
                      : Icons.cloud_done)
                  : provider.dbStatus == 'error'
                      ? Icons.cloud_off
                      : provider.dbStatus == 'conflict'
                          ? Icons.sync_problem
                          : Icons.cloud_sync,
              size: 16,
              color: provider.dbStatus == 'connected'
                  ? (DatabaseService.isMock
                      ? AppColors.warningYellow
                      : AppColors.positiveGreen)
                  : provider.dbStatus == 'error'
                      ? AppColors.dangerRed
                      : provider.dbStatus == 'conflict'
                          ? AppColors.warningYellow
                          : AppColors.warningYellow,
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
