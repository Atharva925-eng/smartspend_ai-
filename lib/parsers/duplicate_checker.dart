import '../models/transaction.dart';

class DuplicateChecker {
  final List<Transaction> _transactions = [];

  bool isDuplicate(Transaction transaction) {
    for (final existing in _transactions) {
      if (existing.amount == transaction.amount &&
          existing.type == transaction.type &&
          existing.merchantOrPerson.toLowerCase() ==
              transaction.merchantOrPerson.toLowerCase() &&
          existing.date.year == transaction.date.year &&
          existing.date.month == transaction.date.month &&
          existing.date.day == transaction.date.day) {
        return true;
      }
    }

    return false;
  }

  bool addTransaction(Transaction transaction) {
    if (isDuplicate(transaction)) {
      return false;
    }

    _transactions.add(transaction);
    return true;
  }

  List<Transaction> getAllTransactions() {
    return List.unmodifiable(_transactions);
  }
}