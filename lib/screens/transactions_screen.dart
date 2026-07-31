import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/transaction.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  static const _teal = Color(0xFF1B3A38);
  static const _lime = Color(0xFFD4FF5C);
  static const _mint = Color(0xFF7FD9A8);
  static const _lavender = Color(0xFFC9BFEA);
  static const _peach = Color(0xFFFFD7BF);

  final _dbHelper = DatabaseHelper();
  final _searchController = TextEditingController();
  List<Transaction> _allTransactions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    _loadTransactions();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTransactions() async {
    final transactions = await _dbHelper.getAllTransactions();
    if (!mounted) return;
    setState(() {
      _allTransactions = transactions;
      _isLoading = false;
    });
  }

  List<Transaction> get _filteredTransactions {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _allTransactions;
    return _allTransactions
        .where((transaction) =>
            transaction.merchantOrPerson.toLowerCase().contains(query) ||
            transaction.category.toLowerCase().contains(query))
        .toList();
  }

  Map<DateTime, List<Transaction>> get _groupedTransactions {
    final groups = <DateTime, List<Transaction>>{};
    for (final transaction in _filteredTransactions) {
      final day = DateTime(transaction.date.year, transaction.date.month, transaction.date.day);
      groups.putIfAbsent(day, () => []).add(transaction);
    }
    return groups;
  }

  String _dateHeading(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    if (date == today) return 'Today';
    if (date == today.subtract(const Duration(days: 1))) return 'Yesterday';
    const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July',
      'August', 'September', 'October', 'November', 'December'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _time(DateTime date) =>
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  IconData _categoryIcon(String category) {
    final value = category.toLowerCase();
    if (value.contains('food')) return Icons.restaurant_rounded;
    if (value.contains('transport')) return Icons.directions_car_rounded;
    if (value.contains('bill')) return Icons.receipt_long_rounded;
    if (value.contains('health')) return Icons.medical_services_rounded;
    if (value.contains('shopping')) return Icons.shopping_bag_rounded;
    if (value.contains('education')) return Icons.school_rounded;
    return Icons.account_balance_wallet_rounded;
  }

  Color _chipColor(int index) {
    const colors = [_lime, _mint, _lavender, _peach];
    return colors[index % colors.length];
  }

  Widget _transactionTile(Transaction transaction, int index) {
    final isDebit = transaction.type.toLowerCase() == 'debit';
    final amountColor = isDebit ? const Color(0xFFE96B5A) : _mint;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      elevation: 0,
      color: const Color(0xFFF9FAFA),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: _chipColor(index), borderRadius: BorderRadius.circular(13)),
            child: Icon(_categoryIcon(transaction.category), color: _teal, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              isDebit ? 'Sent to' : 'Received from',
              style: const TextStyle(color: Color(0xFF7A8987), fontSize: 11),
            ),
            const SizedBox(height: 2),
            Text(
              transaction.merchantOrPerson.isEmpty ? 'Unknown' : transaction.merchantOrPerson,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: _teal, fontWeight: FontWeight.w700, fontSize: 15),
            ),
            const SizedBox(height: 3),
            Text(transaction.category, style: const TextStyle(color: Color(0xFF7A8987), fontSize: 12)),
          ])),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(
              '${isDebit ? '-' : '+'}₹${transaction.amount.toStringAsFixed(2)}',
              style: TextStyle(color: amountColor, fontWeight: FontWeight.w800, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(_time(transaction.date), style: const TextStyle(color: Color(0xFF7A8987), fontSize: 11)),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final groups = _groupedTransactions;
    var tileIndex = 0;
    return Scaffold(
      backgroundColor: Colors.white,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadTransactions,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 215,
                      child: Stack(clipBehavior: Clip.none, children: [
                        Container(
                          height: 184,
                          padding: const EdgeInsets.fromLTRB(12, 44, 12, 0),
                          decoration: const BoxDecoration(
                            color: _teal,
                            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
                          ),
                          child: Row(children: [
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.arrow_back, color: Colors.white),
                            ),
                            const SizedBox(width: 4),
                            const Text('Transactions',
                                style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                            const Spacer(),
                            IconButton(
                              onPressed: () => _showFilterInfo(context),
                              icon: const Icon(Icons.calendar_month_outlined, color: Colors.white),
                            ),
                          ]),
                        ),
                        Positioned(
                          left: 24,
                          right: 24,
                          bottom: 0,
                          child: TextField(
                            controller: _searchController,
                            decoration: InputDecoration(
                              hintText: 'Search merchant or category',
                              hintStyle: const TextStyle(color: Color(0xFFBBCBC9)),
                              prefixIcon: const Icon(Icons.search, color: Colors.white),
                              filled: true,
                              fillColor: const Color(0xFF315654),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: BorderSide.none),
                              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(28), borderSide: const BorderSide(color: Color(0x55FFFFFF))),
                            ),
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Container(
                      height: 24,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                      ),
                    ),
                  ),
                  if (groups.isEmpty)
                    const SliverFillRemaining(
                      child: Center(child: Text('No transactions match your search.')),
                    )
                  else
                    for (final group in groups.entries) ...[
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _DateHeaderDelegate(_dateHeading(group.key)),
                      ),
                      SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) => _transactionTile(group.value[index], tileIndex++),
                          childCount: group.value.length,
                        ),
                      ),
                    ],
                  const SliverToBoxAdapter(child: SizedBox(height: 24)),
                ],
              ),
            ),
    );
  }

  void _showFilterInfo(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Use the search bar to filter merchant names and categories.')),
    );
  }
}

class _DateHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _DateHeaderDelegate(this.title);

  final String title;

  @override
  double get minExtent => 42;

  @override
  double get maxExtent => 42;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(
      color: Colors.white,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(title, style: const TextStyle(color: Color(0xFF1B3A38), fontWeight: FontWeight.w800, fontSize: 16)),
    );
  }

  @override
  bool shouldRebuild(_DateHeaderDelegate oldDelegate) => oldDelegate.title != title;
}
