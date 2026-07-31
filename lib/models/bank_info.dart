/// Data model for a bank's benefit and rate information.
class BankInfo {
  const BankInfo({
    required this.name,
    required this.logoPath,
    required this.shortDescription,
    required this.fdRate,
    required this.fdTenure,
    required this.fdMinAmount,
    required this.rdRate,
    required this.rdTenure,
    required this.rdMinAmount,
    required this.sipRate,
    required this.sipTenure,
    required this.sipMinAmount,
    required this.creditCardHighlights,
    required this.benefits,
  });

  final String name;
  final String logoPath;
  final String shortDescription;

  // FD details
  final String fdRate;
  final String fdTenure;
  final String fdMinAmount;

  // RD details
  final String rdRate;
  final String rdTenure;
  final String rdMinAmount;

  // SIP/Mutual Fund details (bank-linked indicative returns)
  final String sipRate;
  final String sipTenure;
  final String sipMinAmount;

  final List<String> creditCardHighlights;
  final List<String> benefits;

  /// Disclaimer shown throughout the UI — rates are illustrative for demo only.
  static const String rateDisclaimer =
      '⚠ Rates shown are indicative and for demo purposes only. '
      'They do not reflect live or official figures. '
      'Please visit the bank\'s official website for accurate rates.';
}
