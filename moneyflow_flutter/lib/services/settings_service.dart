import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants.dart';

class SettingsService {
  static const String _expenseCategoriesKey = 'expense_categories';
  static const String _incomeCategoriesKey = 'income_categories';
  static const String _accountColorsKey = 'account_colors';

  // 获取支出类别（排除系统类别）
  static Future<List<String>> getExpenseCategories({bool includeSystem = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_expenseCategoriesKey);
    List<String> categories;
    if (json != null) {
      categories = List<String>.from(jsonDecode(json));
    } else {
      categories = List<String>.from(AppConstants.categories['EXPENSE']!);
    }
    if (!includeSystem) {
      categories.remove('坏账/差额调整');
    }
    return categories;
  }

  // 获取收入类别（排除系统类别）
  static Future<List<String>> getIncomeCategories({bool includeSystem = false}) async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_incomeCategoriesKey);
    List<String> categories;
    if (json != null) {
      categories = List<String>.from(jsonDecode(json));
    } else {
      categories = List<String>.from(AppConstants.categories['INCOME']!);
    }
    if (!includeSystem) {
      categories.remove('余额同步');
    }
    return categories;
  }

  // 获取账户颜色
  static Future<List<String>> getAccountColors() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_accountColorsKey);
    if (json != null) {
      return List<String>.from(jsonDecode(json));
    }
    return List<String>.from(AppConstants.colors);
  }

  // 保存支出类别
  static Future<void> setExpenseCategories(List<String> categories) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_expenseCategoriesKey, jsonEncode(categories));
  }

  // 保存收入类别
  static Future<void> setIncomeCategories(List<String> categories) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_incomeCategoriesKey, jsonEncode(categories));
  }

  // 保存账户颜色
  static Future<void> setAccountColors(List<String> colors) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_accountColorsKey, jsonEncode(colors));
  }

  // 添加支出类别
  static Future<void> addExpenseCategory(String category) async {
    final categories = await getExpenseCategories();
    if (!categories.contains(category)) {
      categories.add(category);
      await setExpenseCategories(categories);
    }
  }

  // 添加收入类别
  static Future<void> addIncomeCategory(String category) async {
    final categories = await getIncomeCategories();
    if (!categories.contains(category)) {
      categories.add(category);
      await setIncomeCategories(categories);
    }
  }

  // 删除支出类别
  static Future<void> removeExpenseCategory(String category) async {
    final categories = await getExpenseCategories();
    categories.remove(category);
    await setExpenseCategories(categories);
  }

  // 删除收入类别
  static Future<void> removeIncomeCategory(String category) async {
    final categories = await getIncomeCategories();
    categories.remove(category);
    await setIncomeCategories(categories);
  }

  // 添加账户颜色
  static Future<void> addAccountColor(String color) async {
    final colors = await getAccountColors();
    if (!colors.contains(color)) {
      colors.add(color);
      await setAccountColors(colors);
    }
  }

  // 删除账户颜色
  static Future<void> removeAccountColor(String color) async {
    final colors = await getAccountColors();
    colors.remove(color);
    await setAccountColors(colors);
  }

  // 重置为默认值
  static Future<void> resetToDefaults() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_expenseCategoriesKey);
    await prefs.remove(_incomeCategoriesKey);
    await prefs.remove(_accountColorsKey);
  }
}
