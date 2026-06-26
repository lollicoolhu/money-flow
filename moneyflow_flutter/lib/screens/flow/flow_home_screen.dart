import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../theme/flow_theme.dart';
import '../../widgets/flow/flow_widgets.dart';
import '../../widgets/flow/add_transaction_sheet.dart';
import 'flow_dashboard_screen.dart';
import 'flow_accounts_screen.dart';
import 'flow_transactions_screen.dart';
import 'flow_ledger_screen.dart';
import 'flow_more_screen.dart';

/// Root shell for the Flow redesign: ambient glow, top bar, the five screens in
/// an [IndexedStack], and the floating bottom dock.
class FlowHomeScreen extends StatefulWidget {
  const FlowHomeScreen({super.key});

  @override
  State<FlowHomeScreen> createState() => _FlowHomeScreenState();
}

class _FlowHomeScreenState extends State<FlowHomeScreen>
    with WidgetsBindingObserver {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // 前台恢复时增量拉取
      final provider = context.read<AppProvider>();
      provider.syncData();
    }
  }

  static const _screens = [
    FlowDashboardScreen(),
    FlowAccountsScreen(),
    FlowTransactionsScreen(),
    FlowLedgerScreen(),
    FlowMoreScreen(),
  ];

  void _openAdd() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddTransactionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    final isMobile = MediaQuery.of(context).size.width < 600;
    final hPad = isMobile ? 18.0 : 32.0;

    return Scaffold(
      backgroundColor: c.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: FlowAmbientGlow()),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1180),
                child: Column(
                  children: [
                    _topBar(context, c, hPad),
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(hPad, 14, hPad, 110),
                        child: IndexedStack(
                          index: _index,
                          children: _screens,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: isMobile ? 14 : 22,
            // 手机：两侧留间距并占满宽度；桌面：居中紧凑
            child: isMobile
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: _dock(c, true),
                  )
                : Center(child: _dock(c, false)),
          ),
        ],
      ),
    );
  }

  Widget _topBar(BuildContext context, FlowColors c, double hPad) {
    final provider = context.watch<AppProvider>();
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 6),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c.accent, c.accent2]),
              borderRadius: BorderRadius.circular(11),
              boxShadow: [
                BoxShadow(
                  color: c.accentGlow,
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(Icons.show_chart, size: 17, color: Colors.white),
          ),
          // 页面各自已有大标题，顶栏不再重复标题，仅保留品牌图标与操作按钮
          const Spacer(),
          _iconButton(
            c,
            child: Text(provider.hideAmounts ? '🙈' : '👁',
                style: const TextStyle(fontSize: 15)),
            highlight: provider.hideAmounts,
            onTap: provider.toggleHideAmounts,
          ),
          const SizedBox(width: 8),
          _iconButton(
            c,
            child: Text(c.isDark ? '☀️' : '🌙',
                style: const TextStyle(fontSize: 15)),
            onTap: () =>
                provider.setBrightness(c.isDark ? 'light' : 'dark'),
          ),
        ],
      ),
    );
  }

  Widget _iconButton(FlowColors c,
      {required Widget child, bool highlight = false, VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: c.surface2,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: highlight ? c.accent : c.border),
        ),
        child: child,
      ),
    );
  }

  Widget _dock(FlowColors c, bool isMobile) {
    final Widget row;
    if (isMobile) {
      // 手机：占满宽度，导航项均分，＋按钮固定居中
      Widget nav(IconData icon, String label, int index) =>
          Expanded(child: Center(child: _navButton(c, true, icon, label, index)));
      row = Row(
        mainAxisSize: MainAxisSize.max,
        children: [
          nav(Icons.show_chart, '总览', 0),
          nav(Icons.account_balance_wallet_outlined, '账户', 1),
          _addButton(c),
          nav(Icons.receipt_long_outlined, '流水', 2),
          nav(Icons.menu_book_outlined, '账本', 3),
          nav(Icons.more_horiz, '更多', 4),
        ],
      );
    } else {
      const gap = 10.0;
      row = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _navButton(c, false, Icons.show_chart, '总览', 0),
          const SizedBox(width: gap),
          _navButton(
              c, false, Icons.account_balance_wallet_outlined, '账户', 1),
          const SizedBox(width: gap),
          _addButton(c),
          const SizedBox(width: gap),
          _navButton(c, false, Icons.receipt_long_outlined, '流水', 2),
          const SizedBox(width: gap),
          _navButton(c, false, Icons.menu_book_outlined, '账本', 3),
          const SizedBox(width: gap),
          _navButton(c, false, Icons.more_horiz, '更多', 4),
        ],
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          padding: EdgeInsets.all(isMobile ? 7 : 8),
          decoration: BoxDecoration(
            color: c.glass,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x8C000000),
                blurRadius: 50,
                offset: Offset(0, 18),
              ),
            ],
          ),
          child: row,
        ),
      ),
    );
  }

  Widget _navButton(
      FlowColors c, bool isMobile, IconData icon, String label, int index) {
    final on = _index == index;
    return GestureDetector(
      onTap: () => setState(() => _index = index),
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 8 : 30, vertical: isMobile ? 8 : 10),
        decoration: BoxDecoration(
          color: on ? c.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: on ? c.accent : c.text2),
            const SizedBox(height: 3),
            Text(label,
                style: FlowType.manrope(
                    size: isMobile ? 10 : 11,
                    weight: FontWeight.w600,
                    color: on ? c.accent : c.text2)),
          ],
        ),
      ),
    );
  }

  Widget _addButton(FlowColors c) {
    return GestureDetector(
      onTap: _openAdd,
      child: Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [c.accent, c.accent2]),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: c.accentGlow, blurRadius: 20, offset: const Offset(0, 8)),
          ],
        ),
        child: const Icon(Icons.add, size: 22, color: Colors.white),
      ),
    );
  }
}
