class AppConstants {
  static const List<String> accountTypes = [
    '现金',
    '银行卡',
    '支付宝',
    '微信支付',
    '信用卡',
    '投资账户',
  ];

  static const Map<String, List<String>> categories = {
    'EXPENSE': [
      '餐饮',
      '交通',
      '购物',
      '娱乐',
      '居家',
      '医疗',
      '教育',
      '坏账/差额调整',
      '其他',
    ],
    'INCOME': [
      '工资',
      '奖金',
      '兼职',
      '投资收益',
      '余额同步',
      '其他',
    ],
  };

  static const List<String> colors = [
    '#3B82F6',
    '#EF4444',
    '#10B981',
    '#F59E0B',
    '#6366F1',
    '#EC4899',
    '#8B5CF6',
  ];
}
