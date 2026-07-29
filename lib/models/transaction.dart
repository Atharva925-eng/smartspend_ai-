class Transaction {
  final int? id;
  final double amount;
  final String type;
  final String mode;
  final String merchantOrPerson;
  final DateTime date;
  final String rawMessage;
  final String category;

  // Existing fields used by your parser
  final String sender;
  final bool parsed;
  final String? parseError;

  Transaction({
    this.id,
    required this.amount,
    required this.type,
    required this.mode,
    required this.merchantOrPerson,
    required this.date,
    required this.rawMessage,
    required this.category,
    required this.sender,
    required this.parsed,
    this.parseError,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'amount': amount,
      'type': type,
      'mode': mode,
      'merchantOrPerson': merchantOrPerson,
      'date': date.toIso8601String(),
      'rawMessage': rawMessage,
      'category': category,
    };
  }

  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'],
      amount: (map['amount'] as num).toDouble(),
      type: map['type'],
      mode: map['mode'],
      merchantOrPerson: map['merchantOrPerson'],
      date: DateTime.parse(map['date']),
      rawMessage: map['rawMessage'],
      category: map['category'],

      // These values aren't stored in SQLite, so provide defaults.
      sender: '',
      parsed: true,
      parseError: null,
    );
  }

  @override
  String toString() {
    return 'Transaction('
        'id: $id, '
        'amount: $amount, '
        'type: $type, '
        'mode: $mode, '
        'merchantOrPerson: $merchantOrPerson, '
        'date: $date, '
        'category: $category'
        ')';
  }
}