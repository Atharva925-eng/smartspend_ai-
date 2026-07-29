import 'package:flutter/material.dart';

import '../parsers/insights_generator.dart';
import '../state/dashboard_month_selection.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('AI Insights')),
      body: ValueListenableBuilder<String?>(
        valueListenable: DashboardMonthSelection.selectedMonth,
        builder: (context, selectedMonth, _) {
          if (selectedMonth == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Choose a specific month on the Dashboard to view insights.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return FutureBuilder<List<String>>(
            future: _insightsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final insights = snapshot.data ?? [];
              if (insights.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Not enough transaction data for ${_monthLabel(selectedMonth)} yet.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Your insights for ${_monthLabel(selectedMonth)}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  for (final insight in insights)
                    Card(
                      elevation: 4,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.auto_awesome, color: Colors.deepPurple),
                            const SizedBox(width: 12),
                            Expanded(child: Text(insight)),
                          ],
                        ),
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
}
