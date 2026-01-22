import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/account.dart';
import '../models/transaction.dart';

class GeminiService {
  static Future<String> getFinancialInsights(
    List<Transaction> transactions,
    List<Account> accounts,
    String apiKey,
  ) async {
    if (apiKey.isEmpty) {
      return '保持良好的记账习惯，祝你财富稳步增长。';
    }

    try {
      final model = GenerativeModel(
        model: 'gemini-pro',
        apiKey: apiKey,
      );

      final accountsData = accounts.map((a) => {
        'name': a.name,
        'balance': a.balance,
      }).toList();

      final recentTx = transactions.take(10).map((t) => {
        'type': t.type.name,
        'amount': t.amount,
        'category': t.category,
        'date': t.date.toIso8601String(),
      }).toList();

      final context = '''
基于以下财务数据，提供简短的财务建议（50字以内）：
账户: $accountsData
最近交易: $recentTx
''';

      final content = [Content.text(context)];
      final response = await model.generateContent(content);

      return response.text ?? '保持良好的记账习惯，祝你财富稳步增长。';
    } catch (e) {
      return '无法获取AI建议，请检查网络连接。';
    }
  }
}
