class StepUpSipYear {
  const StepUpSipYear({
    required this.year,
    required this.monthlyInvestmentThatYear,
    required this.totalInvestedTillThisYear,
    required this.valueAtEndOfThisYear,
  });

  final int year;
  final double monthlyInvestmentThatYear;
  final double totalInvestedTillThisYear;
  final double valueAtEndOfThisYear;
}

class StepUpSipResult {
  const StepUpSipResult({
    required this.yearlyBreakdown,
    required this.totalInvested,
    required this.totalReturns,
    required this.maturityValue,
  });

  final List<StepUpSipYear> yearlyBreakdown;
  final double totalInvested;
  final double totalReturns;
  final double maturityValue;
}

class StepUpEmiYear {
  const StepUpEmiYear({
    required this.year,
    required this.emiThatYear,
    required this.totalPaidTillThisYear,
    required this.remainingPrincipalAtEndOfYear,
  });

  final int year;
  final double emiThatYear;
  final double totalPaidTillThisYear;
  final double remainingPrincipalAtEndOfYear;
}

class StepUpEmiResult {
  const StepUpEmiResult({
    required this.yearlyBreakdown,
    required this.totalPaid,
    required this.totalInterestPaid,
    required this.monthsToPayOff,
  });

  final List<StepUpEmiYear> yearlyBreakdown;
  final double totalPaid;
  final double totalInterestPaid;
  final int monthsToPayOff;
}
