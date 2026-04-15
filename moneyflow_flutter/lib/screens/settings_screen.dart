import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../constants.dart';
import '../theme/app_theme.dart';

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
          _buildThemeSection(isDark),
          const SizedBox(height: 24),
          _buildSection('支出类别', _expenseCategories, 'expense', isDark),
          const SizedBox(height: 24),
          _buildSection('收入类别', _incomeCategories, 'income', isDark),
          const SizedBox(height: 24),
          _buildColorSection('账户颜色', _accountColors, isDark),
        ],
      ),
    );
  }

  Widget _buildThemeSection(bool isDark) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final theme = Theme.of(context);
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1e201e) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '主题设置',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              // Theme mode selector
              const Text(
                '主题风格',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildThemeModeButton(
                      context,
                      'Wise',
                      'wise',
                      provider.appThemeMode == 'wise',
                      isDark,
                      () => provider.setThemeMode('wise'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildThemeModeButton(
                      context,
                      'Airbnb',
                      'airbnb',
                      provider.appThemeMode == 'airbnb',
                      isDark,
                      () => provider.setThemeMode('airbnb'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Brightness mode selector
              const Text(
                '显示模式',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildBrightnessButton(
                      context,
                      '浅色',
                      Icons.light_mode,
                      'light',
                      provider.appBrightness == 'light',
                      isDark,
                      () => provider.setBrightness('light'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildBrightnessButton(
                      context,
                      '深色',
                      Icons.dark_mode,
                      'dark',
                      provider.appBrightness == 'dark',
                      isDark,
                      () => provider.setBrightness('dark'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildBrightnessButton(
                      context,
                      '系统',
                      Icons.brightness_auto,
                      'system',
                      provider.appBrightness == 'system',
                      isDark,
                      () => provider.setBrightness('system'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildThemeModeButton(
    BuildContext context,
    String label,
    String mode,
    bool isSelected,
    bool isDark,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? theme.colorScheme.primary : (isDark ? const Color(0xFF2a2c2a) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(12),
          border: isSelected ? null : Border.all(
            color: isDark ? const Color(0xFF3a3c3a) : Colors.grey.shade300,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? theme.colorScheme.onPrimary : (isDark ? Colors.white : Colors.black),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBrightnessButton(
    BuildContext context,
    String label,
    IconData icon,
    String brightness,
    bool isSelected,
    bool isDark,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);
    final primaryColor = theme.colorScheme.primary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withOpacity(0.15)
              : (isDark ? const Color(0xFF2a2c2a) : Colors.grey.shade100),
          borderRadius: BorderRadius.circular(12),
          border: isSelected
              ? Border.all(color: primaryColor, width: 2)
              : Border.all(color: isDark ? const Color(0xFF3a3c3a) : Colors.grey.shade300),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected
                  ? primaryColor
                  : (isDark ? Colors.white70 : Colors.black54),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: isSelected
                    ? primaryColor
                    : (isDark ? Colors.white70 : Colors.black54),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(String title, List<String> items, String type, bool isDark) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1e201e) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor),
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
                color: theme.colorScheme.primary,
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
          ? (isDark ? const Color(0xFF3a3c3a) : Colors.grey.shade300)
          : (isDark ? const Color(0xFF2a2c2a) : Colors.grey.shade100),
      labelStyle: TextStyle(
        color: isDark ? Colors.white : Colors.black,
        fontStyle: isSystemCategory ? FontStyle.italic : FontStyle.normal,
      ),
    );
  }

  Widget _buildColorSection(String title, List<String> colors, bool isDark) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1e201e) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? const Color(0xFF2a2c2a) : AppColors.ringColor),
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
                color: theme.colorScheme.primary,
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
            color: isDark ? const Color(0xFF3a3c3a) : Colors.grey.shade300,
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
