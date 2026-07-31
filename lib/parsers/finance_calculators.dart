import 'dart:math';

import '../models/step_up_results.dart';

/// One common result shape keeps the calculator screen simple.
class FinanceResult {
  const FinanceResult({
    required this.totalInvested,
    required this.estimatedReturns,
    required this.maturityValue,
    this.monthlyEmi,
    this.yearlyBreakdown,
  });

  final double totalInvested;
  final double estimatedReturns;
  final double maturityValue;
  final double? monthlyEmi;
  final List<Map<String, dynamic>>? yearlyBreakdown;
}

/// Pure finance formulas. These methods use no Flutter, database, or SMS data.
class FinanceCalculators {
  /// SIP future value, assuming each monthly deposit is made at the start of
  /// the month (the common SIP calculator convention).
  static FinanceResult calculateSIP(
    double monthlyInvestment,
    double annualReturnRate,
    int years, {
    bool enableStepUp = false,
    double stepUpPercent = 0.0,
  }) {
    final monthlyRate = annualReturnRate / 12 / 100;
    final stepUpRate = enableStepUp ? stepUpPercent / 100 : 0.0;
    var currentMonthlySIP = monthlyInvestment;
    var invested = 0.0;
    var balance = 0.0;
    final breakdown = <Map<String, dynamic>>[];

    for (var year = 1; year <= years; year++) {
      for (var month = 0; month < 12; month++) {
        invested += currentMonthlySIP;
        balance = (balance + currentMonthlySIP) * (1 + monthlyRate);
      }
      breakdown.add({
        'year': year,
        'amount': currentMonthlySIP,
        'increasePercent': enableStepUp && year > 1 ? stepUpPercent : 0.0,
      });
      currentMonthlySIP *= (1 + stepUpRate);
    }

    return FinanceResult(
      totalInvested: invested,
      estimatedReturns: balance - invested,
      maturityValue: balance,
      yearlyBreakdown: breakdown,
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
  /// each month.
  static FinanceResult calculateRD(
    double monthlyDeposit,
    double annualInterestRate,
    int months,
  ) {
    final monthlyRate = annualInterestRate / 12 / 100;
    var invested = 0.0;
    var balance = 0.0;
    final breakdown = <Map<String, dynamic>>[];
    final fullYears = months ~/ 12;
    final remainingMonths = months % 12;

    for (var year = 1; year <= fullYears + (remainingMonths > 0 ? 1 : 0); year++) {
      final monthsInThisYear = (year <= fullYears) ? 12 : remainingMonths;
      for (var m = 0; m < monthsInThisYear; m++) {
        invested += monthlyDeposit;
        balance = (balance + monthlyDeposit) * (1 + monthlyRate);
      }
      breakdown.add({
        'year': year,
        'amount': monthlyDeposit,
        'increasePercent': 0.0,
      });
    }

    return FinanceResult(
      totalInvested: invested,
      estimatedReturns: balance - invested,
      maturityValue: balance,
      yearlyBreakdown: breakdown,
    );
  }

  /// Compound Interest formula: A = P(1 + r/n)^(nt)
  static FinanceResult calculateCompoundInterest(
    double principal,
    double annualInterestRate,
    int years, {
    int compoundingFrequency = 1, // Default Annually
  }) {
    final rate = annualInterestRate / 100;
    final breakdown = <Map<String, dynamic>>[];
    var balance = principal;

    for (var year = 1; year <= years; year++) {
      balance = balance * pow(1 + rate / compoundingFrequency, compoundingFrequency);
      breakdown.add({
        'year': year,
        'amount': principal,
        'increasePercent': 0.0,
        'interestEarnedTillYear': balance - principal,
        'balance': balance,
      });
    }

    return FinanceResult(
      totalInvested: principal,
      estimatedReturns: balance - principal,
      maturityValue: balance,
      yearlyBreakdown: breakdown,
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
