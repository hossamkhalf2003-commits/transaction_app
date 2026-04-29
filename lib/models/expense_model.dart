class ExpenseItem {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final String category;
  final String? attachmentPath;

  ExpenseItem({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.category,
    this.attachmentPath,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'date': date.toIso8601String(),
    'category': category,
    'attachmentPath': attachmentPath,
  };

  factory ExpenseItem.fromJson(Map<String, dynamic> json) => ExpenseItem(
    id: json['id'],
    title: json['title'],
    amount: json['amount'],
    date: DateTime.parse(json['date']),
    category: json['category'],
    attachmentPath: json['attachmentPath'],
  );
}

class IncomeItem {
  final String id;
  final String source;
  final double amount;

  IncomeItem({required this.id, required this.source, required this.amount});

  Map<String, dynamic> toJson() => {
    'id': id,
    'source': source,
    'amount': amount,
  };

  factory IncomeItem.fromJson(Map<String, dynamic> json) => IncomeItem(
    id: json['id'],
    source: json['source'],
    amount: json['amount'],
  );
}
