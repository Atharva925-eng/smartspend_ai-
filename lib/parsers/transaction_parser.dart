import '../models/transaction.dart';
import 'categorizer.dart';

class TransactionParser {
  // ===========================
  // AMOUNT
  // ===========================

  double extractAmount(String message) {
    final amountRegex = RegExp(
      r'(?:Rs\.?|INR)\s*([\d,]+(?:\.\d{1,2})?)',
      caseSensitive: false,
    );

    final match = amountRegex.firstMatch(message);

    if (match == null) {
      return 0;
    }

    try {
      return double.parse(
        match.group(1)!.replaceAll(',', ''),
      );
    } catch (_) {
      return 0;
    }
  }

  // ===========================
  // TRANSACTION TYPE
  // ===========================

  String extractType(String message) {
    final lower = message.toLowerCase();

    const debitPhrases = [
      'debited',
      'paid',
      'spent',
      'sent',
      'withdrawn',
      'purchase',
      'transferred',
    ];

    for (final phrase in debitPhrases) {
      if (lower.contains(phrase)) {
        return 'debit';
      }
    }

    const creditPhrases = [
      'credited',
      'received',
      'refund',
      'deposit',
    ];

    for (final phrase in creditPhrases) {
      if (lower.contains(phrase)) {
        return 'credit';
      }
    }

    // Some banks use "Dr" and "Cr" instead of the full words.  Match them
    // as separate words only, so letters inside normal words cannot match.
    if (RegExp(r'\bdr\b', caseSensitive: false).hasMatch(message)) {
      return 'debit';
    }
    if (RegExp(r'\bcr\b', caseSensitive: false).hasMatch(message)) {
      return 'credit';
    }

    return 'unknown';
  }

  // Offers often mention an amount but are not money that moved in or out of
  // the user's account.  Return false for these before creating a transaction.
  bool isPromotionalOrNonTransactionSms(String message) {
    final lower = message.toLowerCase();

    const promotionalPhrases = [
      'loan offer',
      'pre-approved loan',
      'pre approved loan',
      'loan up to',
      'get a loan',
      'apply for loan',
      'apply now',
      'limited period offer',
      'limited time offer',
      'you are eligible for',
      'terms and conditions apply',
      't&c apply',
    ];

    return promotionalPhrases.any(lower.contains);
  }

  // ===========================
  // PAYMENT MODE
  // ===========================

  String extractMode(String message) {
    final lower = message.toLowerCase();

    if (lower.contains('upi')) {
      return 'UPI';
    }

    if (lower.contains('debit card') ||
        lower.contains('credit card') ||
        lower.contains('card')) {
      return 'Card';
    }

    if (lower.contains('imps')) {
      return 'IMPS';
    }

    if (lower.contains('neft')) {
      return 'NEFT';
    }

    if (lower.contains('rtgs')) {
      return 'RTGS';
    }

    if (lower.contains('netbanking') ||
        lower.contains('net banking')) {
      return 'NetBanking';
    }

    if (lower.contains('atm')) {
      return 'ATM';
    }

    if (lower.contains('pos')) {
      return 'POS';
    }

    if (lower.contains('wallet')) {
      return 'Wallet';
    }

    return 'Unknown';
  }

  // ===========================
  // CLEAN MERCHANT NAME
  // ===========================

  String cleanMerchant(String merchant) {
    return merchant
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll(RegExp(r'[.,]+$'), '')
        .trim();
  }

  // ===========================
  // MERCHANT / PERSON
  // ===========================

  String extractMerchantOrPerson(String message) {
    final patterns = [

      // BOI
      RegExp(
        r'credited\s+to\s+(.+?)\s+via',
        caseSensitive: false,
      ),

      // Received from Rahul via UPI
      RegExp(
        r'received\s+from\s+(.+?)(?:\s+via|\s+on|$)',
        caseSensitive: false,
      ),

      // From Rahul via UPI
      RegExp(
        r'from\s+(.+?)\s+via',
        caseSensitive: false,
      ),

      // Paid to Amazon via UPI
      RegExp(
        r'paid\s+to\s+(.+?)(?:\s+via|\s+on|$)',
        caseSensitive: false,
      ),

      // Sent to Amazon
      RegExp(
        r'sent\s+to\s+(.+?)(?:\s+via|\s+on|$)',
        caseSensitive: false,
      ),

      // Transferred to Amazon
      RegExp(
        r'transferred\s+to\s+(.+?)(?:\s+via|\s+on|$)',
        caseSensitive: false,
      ),

      // to Amazon via
      RegExp(
        r'to\s+(.+?)\s+via',
        caseSensitive: false,
      ),

      // to Amazon on
      RegExp(
        r'to\s+(.+?)\s+on',
        caseSensitive: false,
      ),

      // at DMART using Card
      RegExp(
        r'at\s+(.+?)\s+using',
        caseSensitive: false,
      ),

      // at DMART on
      RegExp(
        r'at\s+(.+?)\s+on',
        caseSensitive: false,
      ),

      // Purchase at DMART
      RegExp(
        r'purchase\s+at\s+(.+?)(?:\s+on|$)',
        caseSensitive: false,
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(message);

      if (match != null) {
        return cleanMerchant(match.group(1)!);
      }
    }

    return 'Unknown';
  }

  // ===========================
  // MAIN PARSER
  // ===========================

 Transaction parseTransactionSms(
  String sender,
  String message,
  ) {
  try {
    if (isPromotionalOrNonTransactionSms(message)) {
      return Transaction(
        amount: 0,
        type: 'unknown',
        mode: 'Unknown',
        merchantOrPerson: 'Unknown',
        category: 'Others',
        date: DateTime.now(),
        rawMessage: message,
        sender: sender,
        parsed: false,
        parseError: 'Promotional or non-transaction SMS',
      );
    }

    final amount = extractAmount(message);

    if (amount <= 0) {
      return Transaction(
        amount: 0,
        type: 'unknown',
        mode: 'Unknown',
        merchantOrPerson: 'Unknown',
        category: 'Others',
        date: DateTime.now(),
        rawMessage: message,
        sender: sender,
        parsed: false,
        parseError: 'Amount not found',
        );
    }

    final type = extractType(message);

    if (type == 'unknown') {
      return Transaction(
        amount: amount,
        type: type,
        mode: 'Unknown',
        merchantOrPerson: 'Unknown',
        category: 'Others',
        date: DateTime.now(),
        rawMessage: message,
        sender: sender,
        parsed: false,
        parseError: 'Transaction type not found',
      );
    }

    final mode = extractMode(message);

    final merchant = extractMerchantOrPerson(message);

    final category = Categorizer.categorizeTransaction(
        merchant,
        mode,
        );

    return Transaction(
      amount: amount,
      type: type,
      mode: mode,
      merchantOrPerson: merchant,
      category: category,
      date: DateTime.now(),
      rawMessage: message,
      sender: sender,
      parsed: true,
      parseError: '',
    );
  } catch (e) {
    return Transaction(
      amount: 0,
      type: 'unknown',
      mode: 'Unknown',
      merchantOrPerson: 'Unknown',
      category: 'Others',
      date: DateTime.now(),
      rawMessage: message,
      sender: sender,
      parsed: false,
      parseError: e.toString(),
    );
  }
}
}
