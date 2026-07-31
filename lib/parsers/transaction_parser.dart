import 'package:flutter/foundation.dart';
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
      RegExp(r'credited\s+to\s+(.+?)\s+via', caseSensitive: false),
      RegExp(r'received\s+from\s+(.+?)(?:\s+via|\s+on|$)', caseSensitive: false),
      RegExp(r'from\s+(.+?)\s+via', caseSensitive: false),
      RegExp(r'paid\s+to\s+(.+?)(?:\s+via|\s+on|$)', caseSensitive: false),
      RegExp(r'sent\s+to\s+(.+?)(?:\s+via|\s+on|$)', caseSensitive: false),
      RegExp(r'transferred\s+to\s+(.+?)(?:\s+via|\s+on|$)', caseSensitive: false),
      RegExp(r'to\s+(.+?)\s+via', caseSensitive: false),
      RegExp(r'to\s+(.+?)\s+on', caseSensitive: false),
      RegExp(r'at\s+(.+?)\s+using', caseSensitive: false),
      RegExp(r'at\s+(.+?)\s+on', caseSensitive: false),
      RegExp(r'purchase\s+at\s+(.+?)(?:\s+on|$)', caseSensitive: false),
      RegExp(r'UPI/(?:[A-Z0-9]+)/(.+?)/', caseSensitive: false),
      RegExp(r'IMPS/(?:[A-Z0-9]+)/(.+?)/', caseSensitive: false),
      RegExp(r'NEFT/(?:[A-Z0-9]+)/(.+?)/', caseSensitive: false),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(message);

      if (match != null) {
        if (kDebugMode) {
          print('Regex Matched: ${pattern.pattern} -> ${match.group(1)}');
        }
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
    String message, {
    int? smsTimestampMs,
  }) {
    if (kDebugMode) {
      print('\n--- Parsing SMS ---');
      print('Raw SMS: $message');
      print('Sender: $sender');
    }

    DateTime transactionDate = smsTimestampMs != null
        ? DateTime.fromMillisecondsSinceEpoch(smsTimestampMs)
        : DateTime.now();

    try {
      if (isPromotionalOrNonTransactionSms(message)) {
        if (kDebugMode) print('Result: Promotional SMS ignored.');
        return Transaction(
          amount: 0,
          type: 'unknown',
          mode: 'Unknown',
          merchantOrPerson: 'Unknown',
          category: 'Others',
          date: transactionDate,
          rawMessage: message,
          sender: sender,
          parsed: false,
          parseError: 'Promotional or non-transaction SMS',
        );
      }

      final amount = extractAmount(message);

      if (amount <= 0) {
        if (kDebugMode) print('Result: Amount not found.');
        return Transaction(
          amount: 0,
          type: 'unknown',
          mode: 'Unknown',
          merchantOrPerson: 'Unknown',
          category: 'Others',
          date: transactionDate,
          rawMessage: message,
          sender: sender,
          parsed: false,
          parseError: 'Amount not found',
        );
      }

      final type = extractType(message);

      if (type == 'unknown') {
        if (kDebugMode) print('Result: Transaction type not found.');
        return Transaction(
          amount: amount,
          type: type,
          mode: 'Unknown',
          merchantOrPerson: 'Unknown',
          category: 'Others',
          date: transactionDate,
          rawMessage: message,
          sender: sender,
          parsed: false,
          parseError: 'Transaction type not found',
        );
      }

      final mode = extractMode(message);

      String merchant = extractMerchantOrPerson(message);

      if (merchant == 'Unknown' || merchant.isEmpty) {
        // Fallback: truncated SMS or sender ID
        merchant = message.length > 30 ? '${message.substring(0, 30)}...' : message;
      }

      final category = Categorizer.categorizeTransaction(merchant, mode);

      if (kDebugMode) {
        print('Parsed successfully: Amount=$amount, Type=$type, Merchant=$merchant, Category=$category, Date=$transactionDate');
      }

      return Transaction(
        amount: amount,
        type: type,
        mode: mode,
        merchantOrPerson: merchant,
        category: category,
        date: transactionDate,
        rawMessage: message,
        sender: sender,
        parsed: true,
        parseError: '',
      );
    } catch (e) {
      if (kDebugMode) print('Error parsing SMS: $e');
      return Transaction(
        amount: 0,
        type: 'unknown',
        mode: 'Unknown',
        merchantOrPerson: 'Unknown',
        category: 'Others',
        date: transactionDate,
        rawMessage: message,
        sender: sender,
        parsed: false,
        parseError: e.toString(),
      );
    }
  }
}
