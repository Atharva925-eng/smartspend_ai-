import 'package:flutter_test/flutter_test.dart';
import 'package:smartspend_ai/parsers/transaction_parser.dart';

void main() {
  late TransactionParser parser;

  setUp(() {
    parser = TransactionParser();
  });

  test('rejects balance-related SMS messages', () {
    final tx = parser.parseTransactionSms(
      'SBI',
      'Your available balance is Rs 5000.00. Thank you.',
    );

    expect(tx.parsed, isFalse);
    expect(tx.amount, 0);
  });

  test('rejects promotional or recharge messages', () {
    final tx = parser.parseTransactionSms(
      'Jio',
      'Recharge offer: Get 100% cashback on recharge of Rs 100.00',
    );

    expect(tx.parsed, isFalse);
  });

  test('accepts real bank transaction and extracts amount and merchant', () {
    final tx = parser.parseTransactionSms(
      'HDFC',
      'Debited Rs 500.00 from A/c XX1234 on 10-02-24 at DMART using Card',
    );

    expect(tx.parsed, isTrue);
    expect(tx.amount, 500.0);
    expect(tx.type, 'debit');
    expect(tx.mode, 'Card');
    expect(tx.merchantOrPerson, 'DMART');
  });
}
