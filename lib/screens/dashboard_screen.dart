import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/transaction.dart';
import '../parsers/export_helper.dart';
import '../state/dashboard_month_selection.dart';
import '../theme/app_theme.dart';
import 'calculator_screen.dart';
import 'insights_screen.dart';
import 'news_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  bool _isLoading = true;
  List<String> _availableMonths = [];
  double _totalIncome = 0;
  double _totalExpense = 0;
  double _totalSavings = 0;
  List<PieChartSectionData> _pieSections = [];
  List<BarChartGroupData> _weeklyBars = [];

  @override
  void initState() {
    super.initState();
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    final months = await _dbHelper.getAvailableMonths();
    if (!DashboardMonthSelection.hasInitialised && months.isNotEmpty) {
      DashboardMonthSelection.selectedMonth.value = months.first;
      DashboardMonthSelection.hasInitialised = true;
    }

    final selectedMonth = DashboardMonthSelection.selectedMonth.value;
    final transactions = selectedMonth == null
        ? await _dbHelper.getAllTransactions()
        : await _dbHelper.getTransactionsForMonth(selectedMonth);
    final categoryRows = selectedMonth == null
        ? await _dbHelper.getTransactionsByCategory()
        : await _dbHelper.getTransactionsByCategoryForMonth(selectedMonth);

    var income = 0.0;
    var expense = 0.0;
    for (final transaction in transactions) {
      if (transaction.type.toLowerCase() == 'credit') income += transaction.amount;
      if (transaction.type.toLowerCase() == 'debit') expense += transaction.amount;
    }

    if (!mounted) return;
    setState(() {
      _availableMonths = months;
      _totalIncome = income;
      _totalExpense = expense;
      _totalSavings = income - expense;
      _pieSections = _createPieSections(categoryRows);
      _weeklyBars = _createWeeklyBars(transactions);
      _isLoading = false;
    });
  }

  List<PieChartSectionData> _createPieSections(List<Map<String, dynamic>> rows) {
    const colors = [
      Colors.red, Colors.blue, Colors.green, Colors.orange,
      Colors.purple, Colors.teal, Colors.brown, Colors.pink,
    ];

    return [
      for (var index = 0; index < rows.length; index++)
        PieChartSectionData(
          value: (rows[index]['total'] as num).toDouble(),
          title: rows[index]['category'] ?? 'Others',
          radius: 90,
          color: colors[index % colors.length],
          titleStyle: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
    ];
  }

  List<BarChartGroupData> _createWeeklyBars(List<Transaction> transactions) {
    final totals = List<double>.filled(7, 0);
    for (final transaction in transactions) {
      if (transaction.type.toLowerCase() == 'debit') {
        totals[transaction.date.weekday - 1] += transaction.amount;
      }
    }
    return [
      for (var index = 0; index < 7; index++)
        BarChartGroupData(
          x: index,
          barRods: [
            BarChartRodData(
              toY: totals[index],
              color: Colors.deepPurple,
              width: 18,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
    ];
  }

  Future<void> _selectMonth(String value) async {
    setState(() => _isLoading = true);
    DashboardMonthSelection.selectedMonth.value = value == 'all' ? null : value;
    await _loadDashboard();
  }

  Future<void> _showExportOptions() async {
    final selectedMonth = DashboardMonthSelection.selectedMonth.value;
    final transactions = selectedMonth == null
        ? await _dbHelper.getAllTransactions()
        : await _dbHelper.getTransactionsForMonth(selectedMonth);
    if (!mounted) return;

    if (transactions.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('There are no transactions to export.')),
      );
      return;
    }

    final format = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('Export as PDF'),
              onTap: () => Navigator.pop(sheetContext, 'pdf'),
            ),
            ListTile(
              leading: const Icon(Icons.table_view),
              title: const Text('Export as Excel'),
              onTap: () => Navigator.pop(sheetContext, 'excel'),
            ),
          ],
        ),
      ),
    );
    if (format == null || !mounted) return;

    try {
      final title = selectedMonth == null
          ? 'SmartSpend AI - All Transactions'
          : 'SmartSpend AI - ${_monthLabel(selectedMonth)}';
      if (format == 'pdf') {
        await ExportHelper.exportTransactionsToPdf(transactions, title);
      } else {
        await ExportHelper.exportTransactionsToExcel(transactions);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $error')),
      );
    }
  }

  String _monthLabel(String yearMonth) {
    final parts = yearMonth.split('-');
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${names[int.parse(parts[1]) - 1]} ${parts[0]}';
  }

  Widget _summaryCard(String title, double amount, Color color, IconData icon) {
    return Card(
      elevation: 5,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(backgroundColor: color, child: Icon(icon, color: Colors.white)),
            const SizedBox(width: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16)),
                const SizedBox(height: 5),
                Text('₹ ${amount.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedValue = DashboardMonthSelection.selectedMonth.value ?? 'all';
    return Scaffold(
      appBar: AppBar(
        title: const Text('SmartSpend AI'),
        actions: [
          IconButton(
            tooltip: 'Finance News',
            icon: const Icon(Icons.newspaper_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NewsScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Export transactions',
            icon: const Icon(Icons.ios_share),
            onPressed: _showExportOptions,
          ),
          IconButton(
            tooltip: 'Investment Calculators',
            icon: const Icon(Icons.calculate_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CalculatorScreen()),
            ),
          ),
          IconButton(
            tooltip: 'AI Insights',
            icon: const Icon(Icons.auto_awesome),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const InsightsScreen()),
            ),
          ),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: AppThemeMode.mode,
            builder: (context, mode, child) => IconButton(
              tooltip: mode == ThemeMode.dark ? 'Use light mode' : 'Use dark mode',
              icon: Icon(mode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode),
              onPressed: AppThemeMode.toggle,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDashboard,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedValue,
                    decoration: const InputDecoration(
                      labelText: 'Dashboard month',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(value: 'all', child: Text('All Time')),
                      for (final month in _availableMonths)
                        DropdownMenuItem(value: month, child: Text(_monthLabel(month))),
                    ],
                    onChanged: (value) {
                      if (value != null) _selectMonth(value);
                    },
                  ),
                  const SizedBox(height: 12),
                  _summaryCard('Total Spending', _totalExpense, Colors.red, Icons.arrow_downward),
                  _summaryCard('Total Income', _totalIncome, Colors.green, Icons.arrow_upward),
                  _summaryCard('Total Savings', _totalSavings, Colors.blue, Icons.savings),
                  const SizedBox(height: 20),
                  const Text('Spending by Category',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 300,
                    child: _pieSections.isEmpty
                        ? const Center(child: Text('No category data yet'))
                        : PieChart(PieChartData(
                            sections: _pieSections,
                            centerSpaceRadius: 50,
                            sectionsSpace: 2,
                          )),
                  ),
                  const SizedBox(height: 40),
                  const Text('Weekly Spending Trend',
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 250,
                    child: BarChart(
                      BarChartData(
                        barGroups: _weeklyBars,
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                                final index = value.toInt();
                                return index >= 0 && index < days.length
                                    ? Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(days[index], style: const TextStyle(fontSize: 12)),
                                      )
                                    : const SizedBox();
                              },
                            ),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: true, reservedSize: 42),
                          ),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
