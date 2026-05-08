enum TransactionType {
  income,
  expense,
  transfer,
  adjustment;

  String toJson() => name.toUpperCase();

  static TransactionType fromJson(String json) {
    return TransactionType.values.firstWhere(
      (e) => e.name.toUpperCase() == json.toUpperCase(),
      orElse: () => TransactionType.expense,
    );
  }
}
