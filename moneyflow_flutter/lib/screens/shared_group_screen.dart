import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../models/user.dart';

/// 共享账本管理页面
class SharedGroupScreen extends StatefulWidget {
  const SharedGroupScreen({super.key});

  @override
  State<SharedGroupScreen> createState() => _SharedGroupScreenState();
}

class _SharedGroupScreenState extends State<SharedGroupScreen> {
  List<PendingInvite> _pendingInvites = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadPendingInvites();
    
    // 🔧 修复: 进入页面时刷新用户和共享组数据
    _refreshAllData();
    
    // 🔧 修复5: 添加自动刷新机制
    _setupAutoRefresh();
  }

  /// 刷新所有数据
  Future<void> _refreshAllData() async {
    final provider = context.read<AppProvider>();
    
    debugPrint('=== SharedGroupScreen: _refreshAllData() called ===');
    debugPrint('Current user: ${provider.currentUser?.username}');
    debugPrint('Current isInSharedGroup: ${provider.isInSharedGroup}');
    debugPrint('Current sharedGroupId: ${provider.currentUser?.sharedGroupId}');
    
    // 强制刷新共享组数据（这会重新获取用户信息和共享组信息）
    await provider.forceRefreshSharedData();
    
    debugPrint('After forceRefreshSharedData:');
    debugPrint('  isInSharedGroup: ${provider.isInSharedGroup}');
    debugPrint('  sharedGroup members: ${provider.sharedGroup?.members}');
    
    // 重新加载待处理邀请
    await _loadPendingInvites();
    
    debugPrint('=== SharedGroupScreen: _refreshAllData() completed ===');
  }

  /// 设置自动刷新机制
  void _setupAutoRefresh() {
    // 每30秒自动刷新一次待处理邀请
    Timer.periodic(const Duration(seconds: 30), (timer) {
      if (mounted) {
        _loadPendingInvites();
        
        // 如果用户在共享组中，也刷新共享组数据
        final provider = context.read<AppProvider>();
        if (provider.isInSharedGroup) {
          provider.forceRefreshSharedData();
        }
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _loadPendingInvites() async {
    final provider = context.read<AppProvider>();
    final invites = await provider.getPendingInvites();
    setState(() {
      _pendingInvites = invites;
    });
  }

  Future<void> _showStartSharedDialog() async {
    final provider = context.read<AppProvider>();
    
    // 显示警告对话框
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.orange.shade700),
            const SizedBox(width: 12),
            const Text('开启共享账本'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '⚠️ 重要提示',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            const Text('• 你的所有数据将与共享成员完全可见'),
            const Text('• 此操作不可恢复，无法退出共享组'),
            const Text('• 需要对方同意才能建立共享'),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.shade200),
              ),
              child: const Text(
                '建立共享后，你和对方的所有账户、交易数据将合并到一个共享账本中，双方都能查看和修改所有数据。',
                style: TextStyle(fontSize: 13),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
            ),
            child: const Text('我已了解，继续'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // 显示选择用户对话框
    if (!mounted) return;
    final invitee = await _showSelectUserDialog();
    if (invitee == null || invitee.isEmpty) return;

    // 发送邀请
    setState(() => _loading = true);
    final error = await provider.sendSharedInvite(invitee);
    setState(() => _loading = false);

    if (!mounted) return;
    if (error.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已发送邀请给 $invitee，等待对方同意'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<String?> _showSelectUserDialog() async {
    final controller = TextEditingController();
    
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('选择要邀请的用户'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: '用户名',
            hintText: '输入对方的用户名',
            border: OutlineInputBorder(),
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('发送邀请'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleAcceptInvite(PendingInvite invite) async {
    final provider = context.read<AppProvider>();
    
    // 显示确认对话框
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('接受共享邀请'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${invite.inviter} 邀请你加入共享账本'),
            const SizedBox(height: 16),
            const Text(
              '接受后：',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const Text('• 你们的所有数据将互相可见'),
            const Text('• 此操作不可恢复'),
            const Text('• 无法退出共享组'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('拒绝'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('同意并加入'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      // 拒绝邀请
      await provider.rejectSharedInvite(invite.inviter);
      _loadPendingInvites();
      return;
    }

    // 接受邀请
    setState(() => _loading = true);
    final error = await provider.acceptSharedInvite(invite.inviter);
    setState(() => _loading = false);

    if (!mounted) return;
    if (error.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('已加入共享账本！'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // 🔧 调试信息
    debugPrint('=== SharedGroupScreen: build() called ===');
    debugPrint('provider.isInSharedGroup: ${provider.isInSharedGroup}');
    debugPrint('provider.currentUser?.username: ${provider.currentUser?.username}');
    debugPrint('provider.currentUser?.isInSharedGroup: ${provider.currentUser?.isInSharedGroup}');
    debugPrint('provider.sharedGroup?.members: ${provider.sharedGroup?.members}');

    return Scaffold(
      appBar: AppBar(
        title: const Text('共享账本'),
        // 🔧 修复8: 添加数据同步状态指示器
        actions: [
          if (provider.isInSharedGroup)
            Container(
              margin: const EdgeInsets.only(right: 16),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: provider.dbStatus == 'connected' 
                            ? Colors.green 
                            : provider.dbStatus == 'syncing'
                                ? Colors.orange
                                : Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      provider.dbStatus == 'connected' 
                          ? '已同步' 
                          : provider.dbStatus == 'syncing'
                              ? '同步中'
                              : '同步失败',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.white70 : Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 待处理邀请
                  if (_pendingInvites.isNotEmpty) ...[
                    Text(
                      '待处理邀请',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._pendingInvites.map((invite) => Card(
                          color: isDark ? Colors.grey.shade800 : null,
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.blue,
                              child: Text(
                                invite.inviter[0].toUpperCase(),
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            title: Text(
                              '${invite.inviter} 邀请你加入共享账本',
                              style: TextStyle(
                                color: isDark ? Colors.white : Colors.black,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              _formatTime(invite.timestamp),
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? Colors.white70 : Colors.grey.shade600,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () async {
                                    await provider.rejectSharedInvite(invite.inviter);
                                    _loadPendingInvites();
                                  },
                                  child: const Text('拒绝'),
                                ),
                                ElevatedButton(
                                  onPressed: () => _handleAcceptInvite(invite),
                                  child: const Text('接受'),
                                ),
                              ],
                            ),
                          ),
                        )),
                    const SizedBox(height: 24),
                  ],

                  // 当前状态
                  if (provider.isInSharedGroup) ...[
                    // 已加入共享组
                    _buildSharedGroupInfo(provider, isDark),
                  ] else ...[
                    // 未加入共享组
                    _buildNotInGroupInfo(isDark),
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildSharedGroupInfo(AppProvider provider, bool isDark) {
    final members = provider.sharedGroup?.members ?? [];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.green.shade900.withOpacity(0.3) : Colors.green.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? Colors.green.shade700 : Colors.green.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green.shade700, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '已加入共享账本',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black,
                      ),
                    ),
                    Text(
                      '你和成员的所有数据已共享',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              // 🔧 修复6: 添加手动刷新按钮
              IconButton(
                onPressed: () async {
                  setState(() => _loading = true);
                  await provider.forceRefreshSharedData();
                  await _loadPendingInvites();
                  setState(() => _loading = false);
                  
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('数据已刷新'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
                icon: Icon(
                  Icons.refresh,
                  color: Colors.green.shade700,
                ),
                tooltip: '刷新数据',
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Text(
              '共享组成员',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black,
              ),
            ),
            const Spacer(),
            Text(
              '${members.length} 人',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white70 : Colors.grey.shade600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...members.map((member) => Card(
              color: isDark ? Colors.grey.shade800 : null,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: member == provider.currentUser?.username
                      ? Colors.blue
                      : Colors.grey,
                  child: Text(
                    member[0].toUpperCase(),
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
                title: Text(
                  member,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  member == provider.currentUser?.username ? '你自己' : '共享成员',
                  style: TextStyle(
                    color: isDark ? Colors.white70 : Colors.grey.shade600,
                    fontSize: 12,
                  ),
                ),
                trailing: member == provider.currentUser?.username
                    ? const Chip(
                        label: Text('你', style: TextStyle(fontSize: 12)),
                        backgroundColor: Colors.blue,
                        labelStyle: TextStyle(color: Colors.white),
                      )
                    : null,
              ),
            )),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _showStartSharedDialog,
          icon: const Icon(Icons.person_add),
          label: const Text('添加新成员'),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? Colors.orange.shade900.withOpacity(0.3) : Colors.orange.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isDark ? Colors.orange.shade700 : Colors.orange.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: Colors.orange.shade700),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '注意：无法移除成员或退出共享组',
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? Colors.white70 : Colors.black87,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNotInGroupInfo(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey.shade800 : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 32,
                    color: isDark ? Colors.white70 : Colors.grey.shade700,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      '共享账本',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                '与家人或朋友共享你的账本数据，实现完全透明的财务管理。',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              const Text(
                '功能特点：',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              _buildFeatureItem('所有账户和交易完全共享'),
              _buildFeatureItem('实时数据同步'),
              _buildFeatureItem('显示数据创建者'),
              _buildFeatureItem('支持多人协作'),
            ],
          ),
        ),
        const SizedBox(height: 24),
        ElevatedButton.icon(
          onPressed: _showStartSharedDialog,
          icon: const Icon(Icons.group_add),
          label: const Text('开启共享账本'),
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 48),
            backgroundColor: Colors.blue,
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, size: 16, color: Colors.green),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    
    if (diff.inMinutes < 1) return '刚刚';
    if (diff.inHours < 1) return '${diff.inMinutes}分钟前';
    if (diff.inDays < 1) return '${diff.inHours}小时前';
    if (diff.inDays < 7) return '${diff.inDays}天前';
    
    return '${time.month}月${time.day}日';
  }
}
