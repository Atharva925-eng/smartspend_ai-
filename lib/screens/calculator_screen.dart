import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../parsers/finance_calculators.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  static const _teal = Color(0xFF1B3A38);
  static const _lime = Color(0xFFD4FF5C);
  static const _lavender = Color(0xFFC9BFEA);
  static const _mint = Color(0xFFDDF4E7);

  int _tab = 0;
  FinanceResult? _result;

  double _sipAmount = 5000;
  double _sipRate = 12;
  double _sipYears = 10;
  bool _sipEnableStepUp = false;
  double _sipStepUpRate = 10;
  double _fdAmount = 100000;
  double _fdRate = 7;
  double _fdYears = 3;
  double _rdAmount = 5000;
  double _rdRate = 7;
  double _rdMonths = 24;
  double _loanAmount = 500000;
  double _loanRate = 10;
  double _loanMonths = 60;
  double _ciAmount = 100000;
  double _ciRate = 7;
  double _ciYears = 5;

  String get _name => const ['SIP', 'FD', 'RD', 'EMI', 'Compound'][_tab];
  bool get _isLoan => _tab == 3;

  @override
  void initState() {
    super.initState();
    _calculate();
  }

  void _selectTab(int index) {
    setState(() {
      _tab = index;
    });
    _calculate();
  }

  void _calculate() {
    setState(() {
      switch (_tab) {
        case 0:
          _result = FinanceCalculators.calculateSIP(_sipAmount, _sipRate, _sipYears.round(), enableStepUp: _sipEnableStepUp, stepUpPercent: _sipStepUpRate);
        case 1:
          _result = FinanceCalculators.calculateFD(_fdAmount, _fdRate, _fdYears.round());
        case 2:
          _result = FinanceCalculators.calculateRD(_rdAmount, _rdRate, _rdMonths.round());
        case 3:
          _result = FinanceCalculators.calculateEMI(_loanAmount, _loanRate, _loanMonths.round());
        case 4:
          _result = FinanceCalculators.calculateCompoundInterest(_ciAmount, _ciRate, _ciYears.round());
      }
    });
  }

  String _money(double value) {
    final whole = value.round().toString();
    final buffer = StringBuffer();
    for (var index = 0; index < whole.length; index++) {
      if (index > 0 && (whole.length - index) % 3 == 0) buffer.write(',');
      buffer.write(whole[index]);
    }
    return '₹$buffer';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F6),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _header(context)),
            SliverToBoxAdapter(
              child: Transform.translate(
                offset: const Offset(0, -20),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _inputCard(),
                ),
              ),
            ),
            if (_result != null)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([_resultSection(_result!)]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
      decoration: const BoxDecoration(
        color: _teal,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 56,
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                ),
                const Expanded(
                  child: Text(
                    'Calculators',
                    style: TextStyle(color: Colors.white, fontSize: 25, fontWeight: FontWeight.w800),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(right: 12),
                  child: Icon(Icons.calculate_rounded, color: _lime),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(5, (index) {
                final selected = index == _tab;
                return Padding(
                  padding: EdgeInsets.only(right: index == 4 ? 0 : 7),
                  child: InkWell(
                    onTap: () => _selectTab(index),
                    borderRadius: BorderRadius.circular(22),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 20),
                      decoration: BoxDecoration(
                        color: selected ? _lime : Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: selected ? _lime : Colors.white.withValues(alpha: 0.55)),
                      ),
                      child: Text(
                        const ['SIP', 'FD', 'RD', 'EMI', 'Compound'][index],
                        textAlign: TextAlign.center,
                        style: TextStyle(color: selected ? _teal : Colors.white, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _inputCard() {
    final sliders = switch (_tab) {
      0 => [
          _slider('Monthly investment', _sipAmount, 500, 50000, 500, _money, (value) => _sipAmount = value),
          _slider('Expected return', _sipRate, 1, 30, 0.5, (v) => '${v.toStringAsFixed(1)}%', (value) => _sipRate = value),
          _slider('Investment period', _sipYears, 1, 30, 1, (v) => '${v.round()} years', (value) => _sipYears = value),
        ],
      1 => [
          _slider('Principal amount', _fdAmount, 1000, 1000000, 1000, _money, (value) => _fdAmount = value),
          _slider('Interest rate', _fdRate, 1, 15, 0.25, (v) => '${v.toStringAsFixed(2)}%', (value) => _fdRate = value),
          _slider('Tenure', _fdYears, 1, 15, 1, (v) => '${v.round()} years', (value) => _fdYears = value),
        ],
      2 => [
          _slider('Monthly deposit', _rdAmount, 500, 50000, 500, _money, (value) => _rdAmount = value),
          _slider('Interest rate', _rdRate, 1, 15, 0.25, (v) => '${v.toStringAsFixed(2)}%', (value) => _rdRate = value),
          _slider('Tenure', _rdMonths, 6, 120, 1, (v) => '${v.round()} months', (value) => _rdMonths = value),
        ],
      3 => [
          _slider('Loan amount', _loanAmount, 10000, 5000000, 10000, _money, (value) => _loanAmount = value),
          _slider('Interest rate', _loanRate, 1, 25, 0.25, (v) => '${v.toStringAsFixed(2)}%', (value) => _loanRate = value),
          _slider('Loan tenure', _loanMonths, 6, 360, 1, (v) => '${v.round()} months', (value) => _loanMonths = value),
        ],
      _ => [
          _slider('Principal amount', _ciAmount, 1000, 1000000, 1000, _money, (value) => _ciAmount = value),
          _slider('Interest rate', _ciRate, 1, 30, 0.5, (v) => '${v.toStringAsFixed(1)}%', (value) => _ciRate = value),
          _slider('Time period', _ciYears, 1, 30, 1, (v) => '${v.round()} years', (value) => _ciYears = value),
        ],
    };

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Color(0x18000000), blurRadius: 18, offset: Offset(0, 7))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$_name calculator', style: const TextStyle(color: _teal, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(_formHint, style: const TextStyle(color: Color(0xFF74827F), fontSize: 14)),
          const SizedBox(height: 16),
          ...sliders,
          if (_tab == 0) ...[
            CheckboxListTile(
              title: const Text('Enable Annual Increment', style: TextStyle(color: _teal, fontWeight: FontWeight.w700, fontSize: 14)),
              value: _sipEnableStepUp,
              activeColor: _lime,
              checkColor: _teal,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              onChanged: (val) {
                setState(() => _sipEnableStepUp = val ?? false);
                _calculate();
              },
            ),
            if (_sipEnableStepUp)
              _slider('Annual Step-up', _sipStepUpRate, 1, 50, 1, (v) => '${v.round()}%', (value) => _sipStepUpRate = value),
          ],
        ],
      ),
    );
  }

  String get _formHint => switch (_tab) {
        0 => 'Grow a monthly investment with compound returns.',
        1 => 'Estimate the maturity amount for a fixed deposit.',
        2 => 'Plan a recurring monthly deposit.',
        3 => 'Estimate your monthly loan instalment.',
        _ => 'Calculate compound interest over time.',
      };

  Widget _slider(
    String label,
    double value,
    double min,
    double max,
    double divisionsStep,
    String Function(double) display,
    ValueChanged<double> onChanged,
  ) {
    final divisions = ((max - min) / divisionsStep).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: const TextStyle(color: _teal, fontWeight: FontWeight.w700)),
              Text(display(value), style: const TextStyle(color: _teal, fontWeight: FontWeight.w800)),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: _lime,
              inactiveTrackColor: const Color(0xFFE5E8E7),
              thumbColor: _teal,
              overlayColor: _lime.withValues(alpha: 0.22),
              trackHeight: 5,
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: (newValue) {
                onChanged(newValue);
                _calculate();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultSection(FinanceResult result) {
    final investedLabel = _isLoan ? 'Loan amount' : 'Invested';
    final returnsLabel = _isLoan ? 'Total interest' : 'Returns';
    final maturityLabel = _isLoan ? 'Total payment' : 'Maturity value';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Your estimate', style: TextStyle(color: _teal, fontSize: 21, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        if (result.monthlyEmi != null) ...[
          _statCard('Monthly EMI', _money(result.monthlyEmi!), _mint, Icons.calendar_month_rounded),
          const SizedBox(height: 10),
        ],
        Row(
          children: [
            Expanded(child: _statCard(investedLabel, _money(result.totalInvested), _lavender, Icons.account_balance_wallet_rounded)),
            const SizedBox(width: 10),
            Expanded(child: _statCard(returnsLabel, _money(result.estimatedReturns), const Color(0xFFD4FF5C), Icons.trending_up_rounded)),
          ],
        ),
        const SizedBox(height: 10),
        _statCard(maturityLabel, _money(result.maturityValue), _mint, Icons.auto_graph_rounded),
        const SizedBox(height: 22),
        const Text('Amount breakdown', style: TextStyle(color: _teal, fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        _donutChart(result, investedLabel, returnsLabel),
        if (result.yearlyBreakdown != null) ...[
          const SizedBox(height: 24),
          const Text('Year-wise breakdown', style: TextStyle(color: _teal, fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          _breakdownTable(result.yearlyBreakdown!),
        ],
      ],
    );
  }

  Widget _breakdownTable(List<Map<String, dynamic>> breakdown) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [BoxShadow(color: Color(0x18000000), blurRadius: 10, offset: Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(const Color(0xFFF0F5F4)),
        dataRowMaxHeight: 56,
        columns: [
          const DataColumn(label: Text('Year', style: TextStyle(color: _teal, fontWeight: FontWeight.bold))),
          DataColumn(label: Text(_tab == 0 || _tab == 2 ? 'Deposit' : 'Principal', style: const TextStyle(color: _teal, fontWeight: FontWeight.bold))),
          if (_tab == 0 && _sipEnableStepUp)
            const DataColumn(label: Text('+%', style: TextStyle(color: _teal, fontWeight: FontWeight.bold))),
        ],
        rows: breakdown.map((row) {
          return DataRow(
            cells: [
              DataCell(Text(row['year'].toString(), style: const TextStyle(color: Color(0xFF556260)))),
              DataCell(Text(_money(row['amount'] as double), style: const TextStyle(color: _teal, fontWeight: FontWeight.w600))),
              if (_tab == 0 && _sipEnableStepUp)
                DataCell(Text('${(row['increasePercent'] as double).round()}%', style: const TextStyle(color: Color(0xFF556260)))),
            ],
          );
        }).toList(),
      ),
    );
  }

  Widget _statCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _teal, size: 20),
          const SizedBox(height: 14),
          Text(label, style: const TextStyle(color: _teal, fontSize: 12, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: _teal, fontSize: 17, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }

  Widget _donutChart(FinanceResult result, String investedLabel, String returnsLabel) {
    final firstValue = result.totalInvested;
    final secondValue = result.estimatedReturns;
    return Container(
      height: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          Expanded(
            child: PieChart(
              PieChartData(
                centerSpaceRadius: 38,
                sectionsSpace: 3,
                sections: [
                  PieChartSectionData(value: firstValue, color: _lime, radius: 48, title: ''),
                  PieChartSectionData(value: secondValue, color: _lavender, radius: 48, title: ''),
                ],
              ),
            ),
          ),
          SizedBox(
            width: 120,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _legend(_lime, investedLabel, _money(firstValue)),
                const SizedBox(height: 16),
                _legend(_lavender, returnsLabel, _money(secondValue)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _legend(Color color, String label, String amount) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(width: 10, height: 10, margin: const EdgeInsets.only(top: 3), decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 7),
        Expanded(child: Text('$label\n$amount', style: const TextStyle(color: _teal, fontSize: 12, height: 1.35, fontWeight: FontWeight.w700))),
      ],
    );
  }
}
