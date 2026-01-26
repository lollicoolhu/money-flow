# 数据兼容性修复

## 问题描述
老用户创建的数据在交易流水页面和系统账本页面无法展示，应用崩溃并显示 `firstWhere` 异常。

## 原因分析
当交易记录引用的账户ID在当前账户列表中不存在时（可能是账户被删除或数据不一致），使用 `firstWhere` 方法会抛出异常导致应用崩溃。

## 修复内容

### 1. 交易流水页面 (transactions_screen.dart)
**移动版列表**:
- 使用 `firstWhere` 的 `orElse` 参数安全查找账户
- 如果账户不存在，返回 `SizedBox.shrink()` 跳过该交易
- 同时处理转出账户和转入账户

**桌面版表格**:
- 使用 `firstWhere` 的 `orElse` 参数安全查找账户
- 如果账户不存在，创建空行并在最后过滤掉
- 确保表格不会因为缺失账户而崩溃

### 2. 系统账本页面 (system_ledger_screen.dart)
- 使用 `firstWhere` 的 `orElse` 参数安全查找账户
- 如果账户不存在，返回 `SizedBox.shrink()` 跳过该调账记录
- 确保系统账本页面正常显示

## 修复代码示例

### 修复前
```dart
final account = accounts.firstWhere((a) => a.id == tx.accountId);
// 如果找不到账户，会抛出 StateError
```

### 修复后
```dart
final account = accounts.cast<dynamic>().firstWhere(
  (a) => a.id == tx.accountId,
  orElse: () => null,
);

// 如果账户不存在，跳过该交易
if (account == null) {
  return const SizedBox.shrink();
}
```

## 影响范围
- ✅ 交易流水页面（移动版和桌面版）
- ✅ 系统账本页面
- ✅ 所有使用 `firstWhere` 查找账户的地方

## 测试建议
1. 使用包含已删除账户交易记录的老数据测试
2. 验证交易流水页面正常显示
3. 验证系统账本页面正常显示
4. 确认不会因为数据不一致而崩溃

## 数据清理建议
虽然应用现在可以容错处理，但建议定期清理无效数据：

### 方案1: 自动清理（推荐）
在数据加载时自动过滤掉引用不存在账户的交易：
```dart
_transactions = _transactions.where((tx) {
  final accountExists = _accounts.any((a) => a.id == tx.accountId);
  final toAccountExists = tx.toAccountId == null || 
                          _accounts.any((a) => a.id == tx.toAccountId);
  return accountExists && toAccountExists;
}).toList();
```

### 方案2: 手动清理
提供一个"数据清理"功能，让用户手动清理无效交易记录。

### 方案3: 数据修复
在删除账户时，同时删除或更新相关的交易记录。

## 预防措施
1. **删除账户时的处理**:
   - 检查是否有交易记录引用该账户
   - 提示用户先删除相关交易或自动删除
   
2. **数据验证**:
   - 在保存数据前验证所有引用的完整性
   - 确保交易记录的账户ID都存在于账户列表中

3. **错误处理**:
   - 所有使用 `firstWhere` 的地方都添加 `orElse` 参数
   - 提供友好的错误提示而不是让应用崩溃

## 版本信息
- **修复版本**: 1.0.1
- **修复日期**: 2026-01-23
- **影响文件**:
  - `lib/screens/transactions_screen.dart`
  - `lib/screens/system_ledger_screen.dart`

## 后续优化
考虑在未来版本中添加：
1. 数据完整性检查工具
2. 自动数据修复功能
3. 数据导出/导入时的验证
4. 更详细的错误日志记录
