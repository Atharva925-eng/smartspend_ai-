import 'package:flutter/material.dart';

import '../parsers/finance_calculators.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _sipAmount = TextEditingController(text: '5000');
  final _sipRate = TextEditingController(text: '12');
  final _sipYears = TextEditingController(text: '10');
  final _fdAmount = TextEditingController(text: '100000');
  final _fdRate = TextEditingController(text: '7');
  final _fdYears = TextEditingController(text: '3');
  final _rdAmount = TextEditingController(text: '5000');
  final _rdRate = TextEditingController(text: '7');
  final _rdMonths = TextEditingController(text: '24');
  final _loanAmount = TextEditingController(text: '500000');
  final _loanRate = TextEditingController(text: '10');
  final _loanMonths = TextEditingController(text: '60');

  FinanceResult? _result;
  String _calculatorName = 'SIP';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() => _result = null);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final controller in [
      _sipAmount, _sipRate, _sipYears, _fdAmount, _fdRate, _fdYears,
      _rdAmount, _rdRate, _rdMonths, _loanAmount, _loanRate, _loanMonths,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  double? _positiveDouble(TextEditingController controller, String label) {
    final value = double.tryParse(controller.text.trim());
    if (value == null || value < 0) {
      _showError('Enter a valid $label (zero or more).');
      return null;
    }
    return value;
  }

  int? _positiveInt(TextEditingController controller, String label) {
    final value = int.tryParse(controller.text.trim());
    if (value == null || value <= 0) {
      _showError('Enter a whole number greater than zero for $label.');
      return null;
    }
    return value;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _calculateSip() {
    final amount = _positiveDouble(_sipAmount, 'monthly investment');
    final rate = _positiveDouble(_sipRate, 'annual return rate');
    final years = _positiveInt(_sipYears, 'years');
    if (amount == null || rate == null || years == null) return;
    if (amount == 0) {
      _showError('Monthly investment must be greater than zero.');
      return;
    }
    setState(() {
      _calculatorName = 'SIP';
      _result = FinanceCalculators.calculateSIP(amount, rate, years);
    });
  }

  void _calculateFd() {
    final amount = _positiveDouble(_fdAmount, 'principal');
    final rate = _positiveDouble(_fdRate, 'annual interest rate');
    final years = _positiveInt(_fdYears, 'years');
    if (amount == null || rate == null || years == null) return;
    if (amount == 0) {
      _showError('Principal amount must be greater than zero.');
      return;
    }
    setState(() {
      _calculatorName = 'FD';
      _result = FinanceCalculators.calculateFD(amount, rate, years);
    });
  }

  void _calculateRd() {
    final amount = _positiveDouble(_rdAmount, 'monthly deposit');
    final rate = _positiveDouble(_rdRate, 'annual interest rate');
    final months = _positiveInt(_rdMonths, 'months');
    if (amount == null || rate == null || months == null) return;
    if (amount == 0) {
      _showError('Monthly deposit must be greater than zero.');
      return;
    }
    setState(() {
      _calculatorName = 'RD';
      _result = FinanceCalculators.calculateRD(amount, rate, months);
    });
  }

  void _calculateEmi() {
    final amount = _positiveDouble(_loanAmount, 'loan amount');
    final rate = _positiveDouble(_loanRate, 'annual interest rate');
    final months = _positiveInt(_loanMonths, 'tenure in months');
    if (amount == null || rate == null || months == null) return;
    if (amount == 0) {
      _showError('Loan amount must be greater than zero.');
      return;
    }
    setState(() {
      _calculatorName = 'Loan EMI';
      _result = FinanceCalculators.calculateEMI(amount, rate, months);
    });
  }

  Widget _field(String label, TextEditingController controller, {bool wholeNumber = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.numberWithOptions(decimal: !wholeNumber),
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
      ),
    );
  }

  Widget _calculatorForm({
    required List<Widget> fields,
    required VoidCallback onCalculate,
  }) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ...fields,
        const SizedBox(height: 4),
        FilledButton.icon(
          onPressed: onCalculate,
          icon: const Icon(Icons.calculate),
          label: const Text('Calculate'),
        ),
        if (_result != null) ...[
          const SizedBox(height: 24),
          Text('$_calculatorName Result', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          if (_result!.monthlyEmi != null)
            _resultCard('Monthly EMI', _result!.monthlyEmi!, Colors.deepPurple),
          _resultCard(
            _calculatorName == 'Loan EMI' ? 'Loan Amount' : 'Total Invested',
            _result!.totalInvested,
            Colors.blue,
          ),
          _resultCard(
            _calculatorName == 'Loan EMI' ? 'Total Interest' : 'Estimated Returns',
            _result!.estimatedReturns,
            Colors.green,
          ),
          _resultCard(
            _calculatorName == 'Loan EMI' ? 'Total Payment' : 'Maturity Value',
            _result!.maturityValue,
            Colors.orange,
          ),
        ],
      ],
    );
  }

  Widget _resultCard(String label, double amount, Color color) {
    return Card(
      elevation: 4,
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color, child: const Icon(Icons.currency_rupee, color: Colors.white)),
        title: Text(label),
        trailing: Text('₹${amount.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Investment Calculators'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [Tab(text: 'SIP'), Tab(text: 'FD'), Tab(text: 'RD'), Tab(text: 'EMI')],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _calculatorForm(
            fields: [
              _field('Monthly investment (₹)', _sipAmount),
              _field('Expected annual return (%)', _sipRate),
              _field('Investment period (years)', _sipYears, wholeNumber: true),
            ],
            onCalculate: _calculateSip,
          ),
          _calculatorForm(
            fields: [
              _field('Principal amount (₹)', _fdAmount),
              _field('Annual interest rate (%)', _fdRate),
              _field('Tenure (years)', _fdYears, wholeNumber: true),
            ],
            onCalculate: _calculateFd,
          ),
          _calculatorForm(
            fields: [
              _field('Monthly deposit (₹)', _rdAmount),
              _field('Annual interest rate (%)', _rdRate),
              _field('Tenure (months)', _rdMonths, wholeNumber: true),
            ],
            onCalculate: _calculateRd,
          ),
          _calculatorForm(
            fields: [
              _field('Loan amount (₹)', _loanAmount),
              _field('Annual interest rate (%)', _loanRate),
              _field('Tenure (months)', _loanMonths, wholeNumber: true),
            ],
            onCalculate: _calculateEmi,
          ),
        ],
      ),
    );
  }
}
