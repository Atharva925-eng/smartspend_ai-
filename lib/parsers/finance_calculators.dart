import 'dart:math';

import '../models/step_up_results.dart';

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

  /// Simulates a SIP where the monthly investment rises once every year.
  static StepUpSipResult calculateStepUpSIP(
    double initialMonthlyInvestment,
    double annualReturnRate,
    int years,
    double annualStepUpPercent,
  ) {
    final monthlyRate = annualReturnRate / 12 / 100;
    final stepUpRate = annualStepUpPercent / 100;
    var monthlyInvestment = initialMonthlyInvestment;
    var invested = 0.0;
    var balance = 0.0;
    final breakdown = <StepUpSipYear>[];

    for (var year = 1; year <= years; year++) {
      for (var month = 0; month < 12; month++) {
        // Deposit first, then let that month's balance earn one month of return.
        invested += monthlyInvestment;
        balance = (balance + monthlyInvestment) * (1 + monthlyRate);
      }
      breakdown.add(StepUpSipYear(
        year: year,
        monthlyInvestmentThatYear: monthlyInvestment,
        totalInvestedTillThisYear: invested,
        valueAtEndOfThisYear: balance,
      ));
      monthlyInvestment *= 1 + stepUpRate;
    }

    return StepUpSipResult(
      yearlyBreakdown: breakdown,
      totalInvested: invested,
      totalReturns: balance - invested,
      maturityValue: balance,
    );
  }

  /// Simulates a reducing-balance loan with the EMI rising every 12 months.
  /// The original EMI is calculated for the requested tenure; higher later EMIs
  /// reduce principal faster and can finish the loan before the original term.
  static StepUpEmiResult calculateStepUpEMI(
    double loanAmount,
    double annualInterestRate,
    int tenureMonths,
    double annualStepUpPercent,
  ) {
    final monthlyRate = annualInterestRate / 12 / 100;
    final initialEmi = calculateEMI(loanAmount, annualInterestRate, tenureMonths)
        .monthlyEmi!;
    final stepUpRate = annualStepUpPercent / 100;
    var emi = initialEmi;
    var remainingPrincipal = loanAmount;
    var totalPaid = 0.0;
    var monthsPaid = 0;
    var year = 1;
    final breakdown = <StepUpEmiYear>[];

    while (remainingPrincipal > 0.01 && monthsPaid < tenureMonths) {
      final paymentForYear = emi;
      for (var month = 0;
          month < 12 && monthsPaid < tenureMonths && remainingPrincipal > 0.01;
          month++) {
        final interest = remainingPrincipal * monthlyRate;
        final payment = min(paymentForYear, remainingPrincipal + interest).toDouble();
        totalPaid += payment;
        remainingPrincipal =
            max(0.0, remainingPrincipal + interest - payment).toDouble();
        monthsPaid++;
      }
      breakdown.add(StepUpEmiYear(
        year: year,
        emiThatYear: paymentForYear,
        totalPaidTillThisYear: totalPaid,
        remainingPrincipalAtEndOfYear: remainingPrincipal,
      ));
      emi *= 1 + stepUpRate;
      year++;
    }

    return StepUpEmiResult(
      yearlyBreakdown: breakdown,
      totalPaid: totalPaid,
      totalInterestPaid: totalPaid - loanAmount,
      monthsToPayOff: monthsPaid,
    );
  }
}
