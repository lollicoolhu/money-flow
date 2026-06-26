import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../services/database_service.dart';
import '../../theme/flow_theme.dart';
import '../../widgets/flow/flow_widgets.dart';
import '../auth_screen.dart';
import '../backup_screen.dart';
import '../settings_screen.dart';
import '../pin_screen.dart';

class FlowMoreScreen extends StatelessWidget {
  const FlowMoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final c = FlowColors.of(context);
    final isMobile = MediaQuery.of(context).size.width < 600;
    final isDark = c.isDark;

    final username = provider.currentUser?.username ?? '访客';
    final isMock = DatabaseService.isMock;
    final online = provider.dbStatus == 'connected';

    final items = <_MoreItem>[
      _MoreItem('🔒', '安全锁', 'PIN 码与生物识别', c.accent, () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PinScreen(
              mode: PinScreenMode.setup,
              onSuccess: () => Navigator.of(context).maybePop(),
            ),
          ),
        );
      }),
      _MoreItem('☁️', '数据备份与恢复', '导出或导入您的数据', c.blue, () {
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const BackupScreen()));
      }),
      _MoreItem('👥', '共享账本', '与家人共同记账', c.income,
          () => _showComingSoon(context, '共享账本')),
      _MoreItem('🔁', '同步设置', isMock ? '本地模式' : '服务器模式 · 已连接', c.gold, () {
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => const SettingsScreen()));
      }),
      _MoreItem('💬', '帮助与反馈', '常见问题与联系我们', c.violet,
          () => _showHelp(context, c)),
    ];

    return FlowStickyHeaderPage(
      header: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: FlowSectionHeader(
          caption: 'SETTINGS',
          title: '更多',
          titleSize: isMobile ? 28 : 40,
        ),
      ),
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _profileCard(c, username, isMock, online),
              const SizedBox(height: 18),
              _toggleCard(context, c, provider, isDark),
              const SizedBox(height: 18),
              _menuCard(c, items),
              const SizedBox(height: 18),
              _logoutButton(context, c),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }

  Widget _profileCard(
      FlowColors c, String username, bool isMock, bool online) {
    final initial =
        username.isNotEmpty ? username.characters.first : '访';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.surface2, c.surface],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c.accent, c.accent2]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(initial,
                style: FlowType.grotesk(
                    size: 23, weight: FontWeight.w700, color: Colors.white)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FlowType.manrope(
                        size: 18, weight: FontWeight.w700, color: c.text)),
                const SizedBox(height: 2),
                Text(isMock ? '本地模式 · 端到端加密' : '服务器模式 · 端到端加密',
                    style: FlowType.manrope(size: 13, color: c.muted)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: c.incomeSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration:
                      BoxDecoration(color: c.income, shape: BoxShape.circle),
                ),
                const SizedBox(width: 6),
                Text(online ? '在线' : '离线',
                    style: FlowType.manrope(
                        size: 12, weight: FontWeight.w600, color: c.income)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _toggleCard(BuildContext context, FlowColors c, AppProvider provider,
      bool isDark) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          _toggleRow(
            c,
            icon: isDark ? '☀️' : '🌙',
            title: isDark ? '浅色模式' : '深色模式',
            value: isDark,
            onTap: () =>
                provider.setBrightness(isDark ? 'light' : 'dark'),
          ),
          Container(height: 1, color: c.border),
          _toggleRow(
            c,
            icon: provider.hideAmounts ? '🙈' : '👁',
            title: '隐私模式',
            subtitle: '隐藏所有金额',
            value: provider.hideAmounts,
            onTap: provider.toggleHideAmounts,
          ),
        ],
      ),
    );
  }

  Widget _toggleRow(
    FlowColors c, {
    required String icon,
    required String title,
    String? subtitle,
    required bool value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: c.accentSoft,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(icon, style: const TextStyle(fontSize: 16)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title,
                      style: FlowType.manrope(
                          size: 14, weight: FontWeight.w600, color: c.text)),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(subtitle,
                        style: FlowType.manrope(size: 12, color: c.muted)),
                  ],
                ],
              ),
            ),
            _switch(c, value),
          ],
        ),
      ),
    );
  }

  Widget _switch(FlowColors c, bool value) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 46,
      height: 27,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: value ? c.accent : c.surface3,
        borderRadius: BorderRadius.circular(999),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 200),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 21,
          height: 21,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  Widget _menuCard(FlowColors c, List<_MoreItem> items) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Container(height: 1, color: c.border),
            _menuRow(c, items[i]),
          ],
        ],
      ),
    );
  }

  Widget _menuRow(FlowColors c, _MoreItem item) {
    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: item.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Text(item.icon, style: const TextStyle(fontSize: 17)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(item.label,
                      style: FlowType.manrope(
                          size: 14, weight: FontWeight.w600, color: c.text)),
                  const SizedBox(height: 1),
                  Text(item.sub,
                      style: FlowType.manrope(size: 12, color: c.muted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: c.muted),
          ],
        ),
      ),
    );
  }

  Widget _logoutButton(BuildContext context, FlowColors c) {
    return GestureDetector(
      onTap: () => _confirmLogout(context),
      child: Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: c.expenseSoft,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: c.expense.withOpacity(0.3)),
        ),
        child: Text('退出登录',
            style: FlowType.manrope(
                size: 14, weight: FontWeight.w700, color: c.expense)),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('退出登录'),
        content: const Text('确定要退出登录吗？'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('取消')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('退出')),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<AppProvider>().logout();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
          (route) => false,
        );
      }
    }
  }

  void _showComingSoon(BuildContext context, String name) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(name),
        content: const Text('该功能正在适配新版界面,敬请期待。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('好的')),
        ],
      ),
    );
  }

  void _showHelp(BuildContext context, FlowColors c) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('帮助与反馈'),
        content: const Text(
            'MoneyFlow 现金流\n\n数据端到端加密,密码仅保存在本地。\n如需帮助或反馈,请通过应用商店页面联系我们。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('好的')),
        ],
      ),
    );
  }
}

class _MoreItem {
  final String icon;
  final String label;
  final String sub;
  final Color color;
  final VoidCallback onTap;
  const _MoreItem(this.icon, this.label, this.sub, this.color, this.onTap);
}
