import 'dart:math';

/// One common result shape keeps the calculator screen simple.
class FinanceResult {
  const FinanceResult({
    required this.totalInvested,
    required this.estimatedReturns,
    required this.maturityValue,
    this.monthlyEmi,
  });

  final double totalInvested;
  final double estimatedReturns;
  final double maturityValue;
  final double? monthlyEmi;
}

/// Pure finance formulas. These methods use no Flutter, database, or SMS data.
class FinanceCalculators {
  /// SIP future value, assuming each monthly deposit is made at the start of
  /// the month (the common SIP calculator convention).
  static FinanceResult calculateSIP(
    double monthlyInvestment,
    double annualReturnRate,
    int years,
  ) {
    final months = years * 12;
    final monthlyRate = annualReturnRate / 12 / 100;
    final invested = monthlyInvestment * months;
    final maturity = monthlyRate == 0
        ? invested
        : monthlyInvestment *
            ((pow(1 + monthlyRate, months) - 1) / monthlyRate) *
            (1 + monthlyRate);
    return FinanceResult(
      totalInvested: invested,
      estimatedReturns: maturity - invested,
      maturityValue: maturity,
    );
  }

  /// FD compound-interest formula: A = P(1 + r/n)^(n*t).
  static FinanceResult calculateFD(
    double principal,
    double annualInterestRate,
    int years, {
    int compoundingFrequency = 4,
  }) {
    final rate = annualInterestRate / 100;
    final maturity = principal *
        pow(1 + rate / compoundingFrequency, compoundingFrequency * years);
    return FinanceResult(
      totalInvested: principal,
      estimatedReturns: maturity - principal,
      maturityValue: maturity,
    );
  }

  /// RD future value using monthly compounding and deposits at the start of
  /// each month, matching the convention used by the SIP formula above.
  static FinanceResult calculateRD(
    double monthlyDeposit,
    double annualInterestRate,
    int months,
  ) {
    final monthlyRate = annualInterestRate / 12 / 100;
    final invested = monthlyDeposit * months;
    final maturity = monthlyRate == 0
        ? invested
        : monthlyDeposit *
            ((pow(1 + monthlyRate, months) - 1) / monthlyRate) *
            (1 + monthlyRate);
    return FinanceResult(
      totalInvested: invested,
      estimatedReturns: maturity - invested,
      maturityValue: maturity,
    );
  }

  /// Standard reducing-balance loan EMI formula.
  static FinanceResult calculateEMI(
    double loanAmount,
    double annualInterestRate,
    int tenureMonths,
  ) {
    final monthlyRate = annualInterestRate / 12 / 100;
    final emi = monthlyRate == 0
        ? loanAmount / tenureMonths
        : loanAmount *
            monthlyRate *
            pow(1 + monthlyRate, tenureMonths) /
            (pow(1 + monthlyRate, tenureMonths) - 1);
    final totalPayment = emi * tenureMonths;
    return FinanceResult(
      totalInvested: loanAmount,
      estimatedReturns: totalPayment - loanAmount,
      maturityValue: totalPayment,
      monthlyEmi: emi,
    );
  }
}
