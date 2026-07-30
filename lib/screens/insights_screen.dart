import 'package:flutter/material.dart';

import '../parsers/insights_generator.dart';
import '../state/dashboard_month_selection.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  static const _teal = Color(0xFF1B3A38);
  static const _lavender = Color(0xFFC9BFEA);
  static const _mintTint = Color(0xFFDDF4E7);
  static const _peach = Color(0xFFF5E9DC);

  final InsightsGenerator _generator = InsightsGenerator();
  late Future<List<String>> _insightsFuture;

  @override
  void initState() {
    super.initState();
    _insightsFuture = _loadInsights();
    DashboardMonthSelection.selectedMonth.addListener(_reloadInsights);
  }

  @override
  void dispose() {
    DashboardMonthSelection.selectedMonth.removeListener(_reloadInsights);
    super.dispose();
  }

  void _reloadInsights() {
    setState(() => _insightsFuture = _loadInsights());
  }

  Future<List<String>> _loadInsights() {
    final month = DashboardMonthSelection.selectedMonth.value;
    return month == null ? Future.value([]) : _generator.generateInsights(month);
  }

  String _monthLabel(String yearMonth) {
    final parts = yearMonth.split('-');
    const names = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December',
    ];
    return '${names[int.parse(parts[1]) - 1]} ${parts[0]}';
  }

  IconData _iconForInsight(String insight) {
    final text = insight.toLowerCase();
    if (text.contains('weekend') || text.contains('weekday')) {
      return Icons.calendar_month_rounded;
    }
    if (text.contains('biggest') || text.contains('expense')) {
      return Icons.monetization_on_rounded;
    }
    if (text.contains('saved') || text.contains('saving')) {
      return Icons.savings_rounded;
    }
    if (text.contains('daily')) return Icons.today_rounded;
    return text.contains('less') || text.contains('down')
        ? Icons.trending_down_rounded
        : Icons.trending_up_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F6),
      body: ValueListenableBuilder<String?>(
        valueListenable: DashboardMonthSelection.selectedMonth,
        builder: (context, selectedMonth, _) {
          return FutureBuilder<List<String>>(
            future: _insightsFuture,
            builder: (context, snapshot) {
              final isLoading = snapshot.connectionState != ConnectionState.done;
              final insights = snapshot.data ?? [];

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(child: _header(context, selectedMonth)),
                  if (isLoading)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator(color: _teal)),
                    )
                  else if (selectedMonth == null || insights.length < 3)
                    SliverFillRemaining(child: _emptyState())
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                      sliver: SliverList.separated(
                        itemCount: insights.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 14),
                        itemBuilder: (context, index) => _insightCard(insights[index], index),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _header(BuildContext context, String? selectedMonth) {
    return Container(
      height: 188,
      padding: EdgeInsets.only(top: MediaQuery.of(context).padding.top),
      decoration: const BoxDecoration(
        color: _teal,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 58,
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                  tooltip: 'Back',
                ),
                const Expanded(
                  child: Text(
                    'AI insights',
                    style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 16),
                  child: Icon(Icons.auto_awesome_rounded, color: _lavender),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            selectedMonth == null
                ? 'Choose a month on Dashboard to begin'
                : 'Your spending story for ${_monthLabel(selectedMonth)}',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFD7E2DF), fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _insightCard(String insight, int index) {
    const colors = [_lavender, _mintTint, _peach];
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors[index % colors.length],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(color: _teal, shape: BoxShape.circle),
                child: Icon(_iconForInsight(insight), color: Colors.white, size: 21),
              ),
              const Icon(Icons.auto_awesome_rounded, color: _teal, size: 19),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            insight,
            style: const TextStyle(
              color: _teal,
              fontSize: 16,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 142,
              height: 118,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Positioned(top: 2, left: 12, child: _Circle(size: 54, color: _lavender)),
                  const Positioned(bottom: 0, right: 8, child: _Circle(size: 82, color: Color(0xFFE5DDF5))),
                  Container(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(color: _teal, shape: BoxShape.circle),
                    child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 28),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Not enough data yet — check back after a few more transactions',
              textAlign: TextAlign.center,
              style: TextStyle(color: _teal, fontSize: 18, height: 1.35, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            const Text(
              'Insights become more useful once the app has at least a few transactions to compare.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF687875), fontSize: 14, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}
