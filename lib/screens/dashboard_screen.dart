import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/transaction.dart';
import '../parsers/export_helper.dart';
import '../parsers/sms_reader.dart';
import '../state/dashboard_month_selection.dart';
import 'bank_benefits_screen.dart';
import 'calculator_screen.dart';
import 'insights_screen.dart';
import 'news_screen.dart';
import 'settings_screen.dart';
import 'transactions_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const _teal = Color(0xFF1B3A38);
  static const _lime = Color(0xFFD4FF5C);
  static const _lavender = Color(0xFFC9BFEA);
  static const _mint = Color(0xFF7FD9A8);
  static const _peach = Color(0xFFFFD7BF);

  final DatabaseHelper _dbHelper = DatabaseHelper();
  bool _isLoading = true;
  List<String> _availableMonths = [];
  List<Transaction> _transactions = [];
  List<Map<String, dynamic>> _categoryRows = [];
  double _income = 0;
  double _spending = 0;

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
    final month = DashboardMonthSelection.selectedMonth.value;
    final transactions = month == null
        ? await _dbHelper.getAllTransactions()
        : await _dbHelper.getTransactionsForMonth(month);
    final categories = month == null
        ? await _dbHelper.getTransactionsByCategory()
        : await _dbHelper.getTransactionsByCategoryForMonth(month);

    var income = 0.0;
    var spending = 0.0;
    for (final transaction in transactions) {
      if (transaction.type.toLowerCase() == 'credit') income += transaction.amount;
      if (transaction.type.toLowerCase() == 'debit') spending += transaction.amount;
    }
    if (!mounted) return;
    setState(() {
      _availableMonths = months;
      _transactions = transactions;
      _categoryRows = categories;
      _income = income;
      _spending = spending;
      _isLoading = false;
    });
  }

  Future<void> _selectMonth(String value) async {
    setState(() => _isLoading = true);
    DashboardMonthSelection.selectedMonth.value = value == 'all' ? null : value;
    await _loadDashboard();
  }

  String _monthLabel(String value) {
    if (value == 'all') return 'All time';
    const names = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
      'August', 'September', 'October', 'November', 'December'];
    final parts = value.split('-');
    return '${names[int.parse(parts[1]) - 1]} ${parts[0]}';
  }

  String _money(double value) => '₹${value.toStringAsFixed(0)}';

  String get _insightText {
    final savings = _income - _spending;
    if (_transactions.isEmpty) return 'Add transactions from SMS to unlock your AI insights.';
    if (savings >= 0) return 'You saved ${_money(savings)} in this period. Keep it up!';
    return 'Your spending is ${_money(-savings)} higher than your income this period.';
  }

  List<PieChartSectionData> get _pieSections {
    const colors = [_lime, _lavender, _mint, _peach, Color(0xFF8ED1E5)];
    return [
      for (var index = 0; index < _categoryRows.length; index++)
        PieChartSectionData(
          value: (_categoryRows[index]['total'] as num).toDouble(),
          color: colors[index % colors.length],
          radius: 30,
          title: '',
        ),
    ];
  }

  Widget _statCard(String title, double amount, Color amountColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [BoxShadow(color: Color(0x18000000), blurRadius: 15, offset: Offset(0, 6))],
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: Color(0xFF6E7D7B), fontSize: 13)),
          const SizedBox(height: 8),
          Text(_money(amount), style: TextStyle(color: amountColor, fontWeight: FontWeight.w800, fontSize: 22)),
        ]),
      ),
    );
  }

  Widget _quickCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: _teal, size: 20),
            ),
            const Spacer(),
            Text(label, style: const TextStyle(color: _teal, fontWeight: FontWeight.w700)),
          ]),
        ),
      ),
    );
  }

  Future<void> _showExportOptions() async {
    if (_transactions.isEmpty) return _showMessage('There are no transactions to export.');
    final format = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(child: Wrap(children: [
        ListTile(leading: const Icon(Icons.picture_as_pdf), title: const Text('Export as PDF'), onTap: () => Navigator.pop(context, 'pdf')),
        ListTile(leading: const Icon(Icons.table_view), title: const Text('Export as Excel'), onTap: () => Navigator.pop(context, 'excel')),
      ])),
    );
    if (format == null) return;
    final selected = DashboardMonthSelection.selectedMonth.value;
    if (format == 'pdf') {
      await ExportHelper.exportTransactionsToPdf(_transactions, 'SmartSpend AI - ${_monthLabel(selected ?? 'all')}');
    } else {
      await ExportHelper.exportTransactionsToExcel(_transactions);
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

  void _showTopSpending() {
    final totals = <String, double>{};
    for (final transaction in _transactions.where((t) => t.type.toLowerCase() == 'debit')) {
      totals[transaction.merchantOrPerson] = (totals[transaction.merchantOrPerson] ?? 0) + transaction.amount;
    }
    final entries = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    _showListSheet('Top spending', entries.take(8).map((entry) => '${entry.key}  •  ${_money(entry.value)}').toList());
  }

  void _showListSheet(String title, List<String> rows) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(height: 420, child: Column(children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
          const SizedBox(height: 8),
          Expanded(child: rows.isEmpty ? const Center(child: Text('No data yet')) : ListView(children: rows.map((row) => ListTile(title: Text(row))).toList())),
        ])),
      ),
    );
  }

  void _showDeveloperMenu() {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Text(
                'Developer Options',
                style: TextStyle(color: _teal, fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.sync_rounded, color: _teal),
              title: const Text('Force SMS Sync', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Fetch and parse latest messages manually'),
              onTap: () async {
                Navigator.pop(context);
                setState(() => _isLoading = true);
                final smsReader = SmsReader();
                await smsReader.printInboxMessages();
                await _loadDashboard();
                _showMessage('SMS Sync completed!');
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_sweep_rounded, color: Colors.red),
              title: const Text('Reset Database', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600)),
              subtitle: const Text('Wipe all transactions to start fresh'),
              onTap: () async {
                Navigator.pop(context);
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Confirm Reset'),
                    content: const Text('This will delete all transactions in your database. This cannot be undone.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        style: TextButton.styleFrom(foregroundColor: Colors.red),
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  setState(() => _isLoading = true);
                  await _dbHelper.resetDatabase();
                  await _loadDashboard();
                  _showMessage('Database wiped successfully!');
                }
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selected = DashboardMonthSelection.selectedMonth.value ?? 'all';
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F6),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDashboard,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Container(
                    height: 218,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    decoration: const BoxDecoration(
                      color: _teal,
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        GestureDetector(
                          onLongPress: _showDeveloperMenu,
                          child: const Text('SmartSpend AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22)),
                        ),
                        const Spacer(),
                        IconButton(onPressed: () { _loadDashboard(); _showMessage('Refreshed'); }, icon: const Icon(Icons.refresh, color: Colors.white)),
                        IconButton(onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())), icon: const Icon(Icons.settings, color: Colors.white)),
                        IconButton(onPressed: () => _showMessage('No new notifications'), icon: const Icon(Icons.notifications_none, color: Colors.white)),
                      ]),
                      const SizedBox(height: 18),
                      const Text('Your money, at a glance', style: TextStyle(color: Color(0xFFD1DCDB))),
                      const SizedBox(height: 14),
                      SizedBox(
                        height: 42,
                        child: ListView(scrollDirection: Axis.horizontal, children: [
                          for (final month in ['all', ..._availableMonths]) Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              selected: selected == month,
                              label: Text(_monthLabel(month)),
                              labelStyle: TextStyle(color: selected == month ? _teal : Colors.white, fontWeight: FontWeight.w600),
                              selectedColor: _lime,
                              backgroundColor: Colors.transparent,
                              side: BorderSide(color: selected == month ? _lime : Colors.white54),
                              onSelected: (_) => _selectMonth(month),
                            ),
                          ),
                        ]),
                      ),
                    ]),
                  ),
                  Transform.translate(
                    offset: const Offset(0, -26),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(children: [
                        _statCard('Spending', _spending, const Color(0xFFE96B5A)),
                        const SizedBox(width: 12),
                        _statCard('Income', _income, _mint),
                      ]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: _lavender, borderRadius: BorderRadius.circular(18)),
                      child: Row(children: [
                        const Icon(Icons.auto_awesome, color: _teal),
                        const SizedBox(width: 10),
                        Expanded(child: Text(_insightText, style: const TextStyle(color: _teal, fontWeight: FontWeight.w600))),
                      ]),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Quick access', style: TextStyle(color: _teal, fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.65,
                        children: [
                          _quickCard(icon: Icons.auto_awesome, label: 'Insights', color: _lime, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InsightsScreen()))),
                          _quickCard(icon: Icons.trending_down, label: 'Top spending', color: _mint, onTap: _showTopSpending),
                          _quickCard(icon: Icons.calculate_outlined, label: 'Calculators', color: _lavender, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalculatorScreen()))),
                          _quickCard(icon: Icons.newspaper_outlined, label: 'Finance news', color: _peach, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewsScreen()))),
                          _quickCard(icon: Icons.ios_share, label: 'Export', color: _lime, onTap: _showExportOptions),
                          _quickCard(icon: Icons.receipt_long, label: 'Transactions', color: _mint, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TransactionsScreen()))),
                          _quickCard(icon: Icons.account_balance_rounded, label: 'Bank Benefits', color: _lavender, onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BankBenefitsScreen()))),
                        ],
                      ),
                      const SizedBox(height: 28),
                      const Text('Spending by category', style: TextStyle(color: _teal, fontSize: 20, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: _categoryRows.isEmpty
                            ? const SizedBox(height: 160, child: Center(child: Text('No spending data yet')))
                            : Row(children: [
                                SizedBox(height: 160, width: 160, child: PieChart(PieChartData(sections: _pieSections, centerSpaceRadius: 43, sectionsSpace: 3))),
                                const SizedBox(width: 12),
                                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  for (var index = 0; index < _categoryRows.length && index < 5; index++) _legendRow(index),
                                ])),
                              ]),
                      ),
                      const SizedBox(height: 90),
                    ]),
                  ),
                ],
              ),
            ),
      bottomNavigationBar: Container(
        color: Colors.white,
        height: 72,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _bottomItem(Icons.home_rounded, true, () {}),
          _bottomItem(Icons.newspaper_outlined, false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewsScreen()))),
          _bottomItem(Icons.calculate_outlined, false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalculatorScreen()))),
          _bottomItem(Icons.auto_awesome, false, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const InsightsScreen()))),
        ]),
      ),
    );
  }

  Widget _legendRow(int index) {
    const colors = [_lime, _lavender, _mint, _peach, Color(0xFF8ED1E5)];
    final row = _categoryRows[index];
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: colors[index % colors.length], shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Expanded(child: Text(row['category'] ?? 'Others', overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
        Text(_money((row['total'] as num).toDouble()), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _bottomItem(IconData icon, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        width: 58,
        height: 58,
        child: Center(
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: active ? _lime : Colors.transparent, borderRadius: BorderRadius.circular(16)),
            child: Icon(icon, color: _teal),
          ),
        ),
      ),
    );
  }
}
