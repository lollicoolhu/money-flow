import 'package:flutter/material.dart';
import '../theme/flow_theme.dart';

/// Number / sign formatting that mirrors the design's `fmt` / `fmtShort`
/// helpers, including privacy-mode masking.
///
/// Uses pure-Dart thousands grouping rather than `intl.NumberFormat`, which
/// throws on Flutter web when the default locale's number symbols are absent.
class FlowFormat {
  static const String _minus = '−'; // − (true minus, matches design)

  /// Group the integer part of a number with commas, keeping [decimals] places.
  static String group(double v, {int decimals = 2}) {
    final s = v.abs().toStringAsFixed(decimals);
    final dotIndex = s.indexOf('.');
    final intPart = dotIndex == -1 ? s : s.substring(0, dotIndex);
    final rest = dotIndex == -1 ? '' : s.substring(dotIndex);
    final buf = StringBuffer();
    for (var i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) buf.write(',');
      buf.write(intPart[i]);
    }
    return '$buf$rest';
  }

  /// Full amount with ¥. [sign] == 'always' adds +/−; otherwise only negatives
  /// get a leading minus. Masked to `¥ ••••••` when [hide].
  static String amount(double n, {String? sign, required bool hide}) {
    if (hide) return '¥ ••••••';
    final neg = n < 0;
    final v = group(n);
    var prefix = '';
    if (sign == 'always') {
      prefix = neg ? _minus : '+';
    } else if (neg) {
      prefix = _minus;
    }
    return '$prefix¥$v';
  }

  /// Magnitude only, ¥ prefixed, no sign. Masked to `••••` when [hide].
  static String short(double n, {required bool hide}) {
    if (hide) return '••••';
    return '¥${group(n)}';
  }

  static const List<String> _weekdays = [
    '周一',
    '周二',
    '周三',
    '周四',
    '周五',
    '周六',
    '周日',
  ];

  static String weekday(DateTime d) => _weekdays[d.weekday - 1];

  /// "6月24日"
  static String dayLabel(DateTime d) => '${d.month}月${d.day}日';

  /// "06/24"
  static String shortDate(DateTime d) =>
      '${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
}

/// Per-category icon + accent color, ported and extended from the design's
/// `catMeta`. Colors resolve against the active [FlowColors] palette.
class FlowCategoryMeta {
  final String icon;
  final Color Function(FlowColors c) colorOf;
  const FlowCategoryMeta(this.icon, this.colorOf);

  static final Map<String, FlowCategoryMeta> _map = {
    '餐饮': FlowCategoryMeta('🍜', (c) => c.accent),
    '购物': FlowCategoryMeta('🛍', (c) => c.blue),
    '交通': FlowCategoryMeta('🚇', (c) => c.gold),
    '住房': FlowCategoryMeta('🏠', (c) => c.accent2),
    '居家': FlowCategoryMeta('🏠', (c) => c.accent2),
    '娱乐': FlowCategoryMeta('🎬', (c) => c.violet),
    '医疗': FlowCategoryMeta('💊', (c) => c.expense),
    '教育': FlowCategoryMeta('📚', (c) => c.blue),
    '工资': FlowCategoryMeta('💰', (c) => c.income),
    '奖金': FlowCategoryMeta('🎁', (c) => c.income),
    '兼职': FlowCategoryMeta('💼', (c) => c.income),
    '投资收益': FlowCategoryMeta('📈', (c) => c.income),
    '余额同步': FlowCategoryMeta('🔄', (c) => c.income),
    '坏账/差额调整': FlowCategoryMeta('⚖️', (c) => c.expense),
    '金额修正': FlowCategoryMeta('🛠', (c) => c.gold),
    '转账': FlowCategoryMeta('🔄', (c) => c.blue),
    '其他': FlowCategoryMeta('📦', (c) => c.muted),
  };

  static FlowCategoryMeta of(String category) =>
      _map[category] ?? _map['其他']!;
}

/// Parse a stored hex color string (e.g. `#3B82F6`) into a [Color].
Color flowParseHex(String hex, {Color fallback = const Color(0xFF8E8170)}) {
  var h = hex.replaceFirst('#', '').trim();
  if (h.length == 6) h = 'FF$h';
  final v = int.tryParse(h, radix: 16);
  if (v == null) return fallback;
  return Color(v);
}
