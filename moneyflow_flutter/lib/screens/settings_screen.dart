import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../constants.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  List<String> _expenseCategories = [];
  List<String> _incomeCategories = [];
  List<String> _accountColors = [];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    final provider = context.read<AppProvider>();
    setState(() {
      _expenseCategories = List.from(provider.expenseCategories);
      _incomeCategories = List.from(provider.incomeCategories);
      _accountColors = List.from(provider.accountColors);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('自定义设置'),
        actions: [
          IconButton(
            icon: const Icon(Icons.restore),
            tooltip: '恢复默认',
            onPressed: _resetToDefaults,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSection('支出类别', _expenseCategories, 'expense', isDark),
          const SizedBox(height: 24),
          _buildSection('收入类别', _incomeCategories, 'income', isDark),
          const SizedBox(height: 24),
          _buildColorSection('账户颜色', _accountColors, isDark),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<String> items, String type, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                color: Colors.blue,
                onPressed: () => _showAddCategoryDialog(type),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((item) => _buildCategoryChip(item, type, isDark)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String category, String type, bool isDark) {
    final isSystemCategory = category == '坏账/差额调整' || category == '余额同步';
    
    return Chip(
      label: Text(category),
      deleteIcon: isSystemCategory ? null : const Icon(Icons.close, size: 18),
      onDeleted: isSystemCategory ? null : () => _removeCategory(category, type),
      backgroundColor: isSystemCategory 
          ? (isDark ? Colors.grey.shade700 : Colors.grey.shade300)
          : (isDark ? Colors.grey.shade800 : Colors.grey.shade200),
      labelStyle: TextStyle(
        color: isDark ? Colors.white : Colors.black,
        fontStyle: isSystemCategory ? FontStyle.italic : FontStyle.normal,
      ),
    );
  }

  Widget _buildColorSection(String title, List<String> colors, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                color: Colors.blue,
                onPressed: _showAddColorDialog,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: colors.map((color) => _buildColorItem(color, isDark)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildColorItem(String colorHex, bool isDark) {
    final color = _parseColor(colorHex);
    return GestureDetector(
      onTap: () => _removeColor(colorHex),
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
            width: 2,
          ),
        ),
        child: Center(
          child: Icon(
            Icons.close,
            color: Colors.white.withOpacity(0.7),
            size: 20,
          ),
        ),
      ),
    );
  }

  Color _parseColor(String colorString) {
    try {
      if (colorString.startsWith('#')) {
        return Color(int.parse(colorString.substring(1), radix: 16) + 0xFF000000);
      }
      return Colors.grey;
    } catch (e) {
      return Colors.grey;
    }
  }

  Future<void> _showAddCategoryDialog(String type) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('添加${type == 'expense' ? '支出' : '收入'}类别'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '输入类别名称',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('添加'),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      final provider = context.read<AppProvider>();
      if (type == 'expense') {
        if (!_expenseCategories.contains(result)) {
          _expenseCategories.add(result);
          await provider.updateExpenseCategories(_expenseCategories);
          setState(() {});
        }
      } else {
        if (!_incomeCategories.contains(result)) {
          _incomeCategories.add(result);
          await provider.updateIncomeCategories(_incomeCategories);
          setState(() {});
        }
      }
    }
  }

  Future<void> _showAddColorDialog() async {
    final controller = TextEditingController();
    String? errorText;
    
    final result = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('添加颜色'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: '输入色值，如 #FF5733',
                  labelText: '颜色值',
                  border: const OutlineInputBorder(),
                  errorText: errorText,
                  prefixIcon: controller.text.isNotEmpty && _isValidColor(controller.text)
                      ? Container(
                          margin: const EdgeInsets.all(8),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: _parseColor(controller.text),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        )
                      : null,
                ),
                onChanged: (value) {
                  setDialogState(() {
                    if (value.isEmpty) {
                      errorText = null;
                    } else if (!_isValidColor(value)) {
                      errorText = '无效的颜色格式';
                    } else if (_accountColors.contains(value.toUpperCase()) || 
                               _accountColors.contains(value.toLowerCase())) {
                      errorText = '颜色已存在';
                    } else {
                      errorText = null;
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
              Text(
                '格式: #RRGGBB (如 #3B82F6)',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () {
                final value = controller.text.trim();
                if (_isValidColor(value) && errorText == null) {
                  Navigator.pop(context, value.toUpperCase());
                }
              },
              child: const Text('添加'),
            ),
          ],
        ),
      ),
    );

    if (result != null) {
      final provider = context.read<AppProvider>();
      _accountColors.add(result);
      await provider.updateAccountColors(_accountColors);
      setState(() {});
    }
  }

  bool _isValidColor(String value) {
    if (!value.startsWith('#')) return false;
    if (value.length != 7) return false;
    try {
      int.parse(value.substring(1), radix: 16);
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> _removeCategory(String category, String type) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除类别'),
        content: Text('确定要删除"$category"吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final provider = context.read<AppProvider>();
      if (type == 'expense') {
        _expenseCategories.remove(category);
        await provider.updateExpenseCategories(_expenseCategories);
      } else {
        _incomeCategories.remove(category);
        await provider.updateIncomeCategories(_incomeCategories);
      }
      setState(() {});
    }
  }

  Future<void> _removeColor(String color) async {
    if (_accountColors.length <= 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('至少保留一个颜色')),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('删除颜色'),
        content: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: _parseColor(color),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 12),
            const Text('确定要删除这个颜色吗？'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('删除', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final provider = context.read<AppProvider>();
      _accountColors.remove(color);
      await provider.updateAccountColors(_accountColors);
      setState(() {});
    }
  }

  Future<void> _resetToDefaults() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('恢复默认设置'),
        content: const Text('确定要恢复所有类别和颜色为默认值吗？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确定'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final provider = context.read<AppProvider>();
      final defaultExpense = List<String>.from(AppConstants.categories['EXPENSE']!);
      final defaultIncome = List<String>.from(AppConstants.categories['INCOME']!);
      final defaultColors = List<String>.from(AppConstants.colors);
      
      await provider.updateExpenseCategories(defaultExpense);
      await provider.updateIncomeCategories(defaultIncome);
      await provider.updateAccountColors(defaultColors);
      
      setState(() {
        _expenseCategories = defaultExpense;
        _incomeCategories = defaultIncome;
        _accountColors = defaultColors;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('已恢复默认设置')),
        );
      }
    }
  }
}
