import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';

/// 格式化金额，如果隐藏模式则显示 ***
String formatAmount(BuildContext context, double amount, {bool showSign = false}) {
  final provider = context.read<AppProvider>();
  if (provider.hideAmounts) {
    return '****';
  }
  
  if (showSign && amount >= 0) {
    return '+¥${amount.toStringAsFixed(2)}';
  }
  return '¥${amount.toStringAsFixed(2)}';
}

/// 格式化金额（不带货币符号）
String formatAmountPlain(BuildContext context, double amount) {
  final provider = context.read<AppProvider>();
  if (provider.hideAmounts) {
    return '****';
  }
  return amount.toStringAsFixed(2);
}
