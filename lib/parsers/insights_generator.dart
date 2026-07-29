import '../db/database_helper.dart';
import '../models/transaction.dart';

/// Creates human-readable finance insights using only saved SQLite data.
/// No AI service or internet connection is needed.
class InsightsGenerator {
  InsightsGenerator({DatabaseHelper? databaseHelper})
      : _dbHelper = databaseHelper ?? DatabaseHelper();

  final DatabaseHelper _dbHelper;

  /// Compares debit totals for every category that exists in both months.
  Future<List<String>> compareCategorySpending(
    String currentMonth,
    String previousMonth,
  ) async {
    final current = await _categoryTotals(currentMonth);
    final previous = await _categoryTotals(previousMonth);
    final insights = <String>[];

    for (final entry in current.entries) {
      final previousTotal = previous[entry.key];
      if (previousTotal == null || previousTotal <= 0) continue;

      final percent = ((entry.value - previousTotal) / previousTotal * 100).abs();
      if (percent < 1) continue;

      final direction = entry.value > previousTotal ? 'higher' : 'lower';
      insights.add(
        'You spent ₹${_money(entry.value)} on ${entry.key} this month, '
        'which is ${percent.round()}% $direction than last month.',
      );
    }

    return insights;
  }

  /// Compares total debit spending on Saturday/Sunday with Monday-Friday.
  String? detectWeekendVsWeekdaySpending(List<Transaction> transactions) {
    double weekend = 0;
    double weekday = 0;

    for (final transaction in transactions) {
      if (transaction.type.toLowerCase() != 'debit') continue;
      if (transaction.date.weekday == DateTime.saturday ||
          transaction.date.weekday == DateTime.sunday) {
        weekend += transaction.amount;
      } else {
        weekday += transaction.amount;
      }
    }

    if (weekend == 0 && weekday == 0) return null;
    if (weekend > weekday) return 'Most of your spending occurs on weekends.';
    if (weekday > weekend) return 'Most of your spending occurs on weekdays.';
    return 'Your weekday and weekend spending are almost the same.';
  }

  /// Returns the average daily debit spending for one category in one month.
  Future<String?> getDailyAverageForCategory(
    String category,
    String yearMonth,
  ) async {
    final transactions = await _dbHelper.getTransactionsForMonth(yearMonth);
    final total = transactions
        .where((transaction) =>
            transaction.type.toLowerCase() == 'debit' &&
            transaction.category.toLowerCase() == category.toLowerCase())
        .fold<double>(0, (sum, transaction) => sum + transaction.amount);

    if (total == 0) return null;

    final parts = yearMonth.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final now = DateTime.now();
    final daysToUse = year == now.year && month == now.month
        ? now.day
        : DateTime(year, month + 1, 0).day;

    return 'You spend approximately ₹${_money(total / daysToUse)} daily on $category.';
  }

  /// Finds the single largest debit transaction in the selected month.
  Future<String?> getBiggestExpense(String yearMonth) async {
    final transactions = await _dbHelper.getTransactionsForMonth(yearMonth);
    final expenses = transactions
        .where((transaction) => transaction.type.toLowerCase() == 'debit')
        .toList();

    if (expenses.isEmpty) return null;

    expenses.sort((a, b) => b.amount.compareTo(a.amount));
    final biggest = expenses.first;
    final name = biggest.merchantOrPerson.trim().isEmpty ||
            biggest.merchantOrPerson == 'Unknown'
        ? 'an unknown merchant'
        : biggest.merchantOrPerson;
    return 'Your biggest expense this month was $name at ₹${_money(biggest.amount)}.';
  }

  /// Compares monthly savings, where savings = credits - debits.
  Future<String?> compareSavings(
    String currentMonth,
    String previousMonth,
  ) async {
    final current = await _dbHelper.getTransactionsForMonth(currentMonth);
    final previous = await _dbHelper.getTransactionsForMonth(previousMonth);
    if (previous.isEmpty) return null;

    final difference = _savings(current) - _savings(previous);
    if (difference == 0) return 'Your savings are the same as last month.';

    final direction = difference > 0 ? 'more' : 'less';
    return 'You saved ₹${_money(difference.abs())} $direction than last month.';
  }

  /// Combines all useful insights for one selected month.
  Future<List<String>> generateInsights(String yearMonth) async {
    final currentTransactions = await _dbHelper.getTransactionsForMonth(yearMonth);
    if (currentTransactions.isEmpty) return [];

    final insights = <String>[];
    final previousMonth = _previousMonth(yearMonth);
    final previousTransactions =
        await _dbHelper.getTransactionsForMonth(previousMonth);

    if (previousTransactions.isNotEmpty) {
      insights.addAll(await compareCategorySpending(yearMonth, previousMonth));
      final savingsInsight = await compareSavings(yearMonth, previousMonth);
      if (savingsInsight != null) insights.add(savingsInsight);
    }

    final timingInsight = detectWeekendVsWeekdaySpending(currentTransactions);
    if (timingInsight != null) insights.add(timingInsight);

    final biggestExpense = await getBiggestExpense(yearMonth);
    if (biggestExpense != null) insights.add(biggestExpense);

    final categoryTotals = await _categoryTotals(yearMonth);
    if (categoryTotals.isNotEmpty) {
      final topCategory = categoryTotals.entries.reduce(
        (a, b) => a.value >= b.value ? a : b,
      );
      final dailyAverage = await getDailyAverageForCategory(
        topCategory.key,
        yearMonth,
      );
      if (dailyAverage != null) insights.add(dailyAverage);
    }

    return insights;
  }

  Future<Map<String, double>> _categoryTotals(String yearMonth) async {
    final rows = await _dbHelper.getTransactionsByCategoryForMonth(yearMonth);
    return {
      for (final row in rows)
        (row['category'] ?? 'Others') as String:
            (row['total'] as num).toDouble(),
    };
  }

  double _savings(List<Transaction> transactions) {
    var income = 0.0;
    var spending = 0.0;
    for (final transaction in transactions) {
      if (transaction.type.toLowerCase() == 'credit') income += transaction.amount;
      if (transaction.type.toLowerCase() == 'debit') spending += transaction.amount;
    }
    return income - spending;
  }

  String _previousMonth(String yearMonth) {
    final parts = yearMonth.split('-');
    return DateTime(int.parse(parts[0]), int.parse(parts[1]) - 1)
        .toIso8601String()
        .substring(0, 7);
  }

  String _money(double amount) => amount.toStringAsFixed(0);
}
