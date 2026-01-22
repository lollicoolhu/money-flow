enum TransactionType {
  income,
  expense,
  transfer;

  String toJson() => name.toUpperCase();
  
  static TransactionType fromJson(String json) {
    return TransactionType.values.firstWhere(
      (e) => e.name.toUpperCase() == json.toUpperCase(),
      orElse: () => TransactionType.expense,
    );
  }
}
