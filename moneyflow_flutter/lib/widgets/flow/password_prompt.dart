import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../services/database_service.dart';
import '../../theme/flow_theme.dart';

/// 敏感操作（改余额 / 删账户）前要求输入登录密码。
/// 演示(mock)模式直接放行。返回 true 表示验证通过。
Future<bool> requirePassword(
  BuildContext context, {
  String title = '安全验证',
  String subtitle = '请输入登录密码以继续',
}) async {
  if (DatabaseService.isMock) return true; // 演示模式无需密码
  final provider = context.read<AppProvider>();
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) =>
        _PasswordDialog(provider: provider, title: title, subtitle: subtitle),
  );
  return ok ?? false;
}

class _PasswordDialog extends StatefulWidget {
  final AppProvider provider;
  final String title;
  final String subtitle;
  const _PasswordDialog({
    required this.provider,
    required this.title,
    required this.subtitle,
  });

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _ctrl = TextEditingController();
  bool _verifying = false;
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final pwd = _ctrl.text;
    if (pwd.isEmpty) {
      setState(() => _error = '请输入密码');
      return;
    }
    setState(() {
      _verifying = true;
      _error = null;
    });
    final ok = await widget.provider.verifyPassword(pwd);
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _verifying = false;
        _error = '密码错误';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = FlowColors.of(context);
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: c.border),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title,
                style: FlowType.manrope(
                    size: 16, weight: FontWeight.w700, color: c.text)),
            const SizedBox(height: 4),
            Text(widget.subtitle,
                style: FlowType.manrope(size: 12, color: c.muted)),
            const SizedBox(height: 16),
            TextField(
              controller: _ctrl,
              obscureText: true,
              autofocus: true,
              onSubmitted: (_) => _submit(),
              style: FlowType.manrope(size: 15, color: c.text),
              decoration: InputDecoration(
                hintText: '登录密码',
                hintStyle: FlowType.manrope(size: 15, color: c.muted),
                errorText: _error,
                filled: true,
                fillColor: c.surface2,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: c.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: c.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: c.accent),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(false),
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        color: c.surface2,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: c.border),
                      ),
                      child: Text('取消',
                          style: FlowType.manrope(
                              size: 14,
                              weight: FontWeight.w600,
                              color: c.text2)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: _verifying ? null : _submit,
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [c.accent, c.accent2]),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: _verifying
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Text('确认',
                              style: FlowType.manrope(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: Colors.white)),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
