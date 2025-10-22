class KakeboTransaction {
  final int? id;
  final DateTime date;
  final double amount;
  final String category;
  final bool isExpense; // true for expense, false for income
  final String? description;

  KakeboTransaction({
    this.id,
    required this.date,
    required this.amount,
    required this.category,
    required this.isExpense,
    this.description,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date.toIso8601String(),
      'amount': amount,
      'category': category,
      'isExpense': isExpense ? 1 : 0,
      'description': description,
    };
  }

  factory KakeboTransaction.fromMap(Map<String, dynamic> map) {
    return KakeboTransaction(
      id: map['id'] as int?,
      date: DateTime.parse(map['date'] as String),
      amount: map['amount'] as double,
      category: map['category'] as String,
      isExpense: (map['isExpense'] as int) == 1,
      description: map['description'] as String?,
    );
  }

  KakeboTransaction copyWith({
    int? id,
    DateTime? date,
    double? amount,
    String? category,
    bool? isExpense,
    String? description,
  }) {
    return KakeboTransaction(
      id: id ?? this.id,
      date: date ?? this.date,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      isExpense: isExpense ?? this.isExpense,
      description: description ?? this.description,
    );
  }
}
