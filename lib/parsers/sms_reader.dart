import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:another_telephony/telephony.dart';
import '../db/database_helper.dart';
import '../models/transaction.dart';
import 'transaction_parser.dart';

class SmsReader {
  final Telephony _telephony = Telephony.instance;
  final TransactionParser _parser = TransactionParser();
  final DatabaseHelper dbHelper = DatabaseHelper();

  Future<List<SmsMessage>> getInboxMessages() async {
    final status = await Permission.sms.status;

    if (!status.isGranted) {
      debugPrint('SMS Reader: SMS permission is NOT granted.');
      return [];
    }

    try {
      // SmsColumn.DATE gives milliseconds-since-epoch for the real SMS timestamp.
      final List<SmsMessage> messages = await _telephony.getInboxSms(
        columns: [
          SmsColumn.ADDRESS,
          SmsColumn.BODY,
          SmsColumn.DATE, // real timestamp — NOT DateTime.now()
        ],
      );

      debugPrint('SMS Reader: ${messages.length} messages found.');
      return messages;
    } catch (e) {
      debugPrint('SMS Reader Error: $e');
      return [];
    }
  }

  Future<void> printInboxMessages() async {
    final List<SmsMessage> messages = await getInboxMessages();

    debugPrint('');
    debugPrint('========== SMARTSPEND AI ==========');
    debugPrint('Total SMS: ${messages.length}');
    debugPrint('');

    for (final sms in messages) {
      // ✅ FIX: pass the real SMS epoch timestamp so the parser does NOT
      //         fall back to DateTime.now().  sms.date is an int? (ms epoch).
      final Transaction transaction = _parser.parseTransactionSms(
        sms.address ?? 'Unknown',
        sms.body ?? '',
        smsTimestampMs: sms.date,
      );

      debugPrint('==========================================');
      debugPrint('Sender      : ${transaction.sender}');
      debugPrint('Amount      : ₹${transaction.amount}');
      debugPrint('Type        : ${transaction.type}');
      debugPrint('Mode        : ${transaction.mode}');
      debugPrint('Merchant    : ${transaction.merchantOrPerson}');
      debugPrint('Category    : ${transaction.category}');
      debugPrint('Date        : ${transaction.date}');
      debugPrint('Parsed      : ${transaction.parsed}');

      if (!transaction.parsed) {
        debugPrint('Reason      : ${transaction.parseError}');
      }

      debugPrint('Raw SMS     : ${transaction.rawMessage}');

      if (transaction.parsed) {
        final bool exists = await dbHelper.checkDuplicate(transaction);

        if (!exists) {
          await dbHelper.insertTransaction(transaction);
          debugPrint('✅ Saved to SQLite');
        } else {
          debugPrint('⚠ Duplicate skipped');
        }
      }

      debugPrint('==========================================');
      debugPrint('');
    }

    debugPrint('========== END OF SMARTSPEND AI ==========');
  }
}