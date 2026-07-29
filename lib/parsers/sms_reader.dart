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
      final List<SmsMessage> messages = await _telephony.getInboxSms(
        columns: [
          SmsColumn.ADDRESS,
          SmsColumn.BODY,
          SmsColumn.DATE,
        ],
      );

      debugPrint("SMS Reader: ${messages.length} messages found.");

      return messages;
    } catch (e) {
      debugPrint("SMS Reader Error: $e");
      return [];
    }
  }

  Future<void> printInboxMessages() async {
    final List<SmsMessage> messages = await getInboxMessages();

    debugPrint("");
    debugPrint("========== SMARTSPEND AI ==========");
    debugPrint("Total SMS: ${messages.length}");
    debugPrint("");

    for (final sms in messages) {
      final Transaction transaction = _parser.parseTransactionSms(
        sms.address ?? "Unknown",
        sms.body ?? "",
      );

      debugPrint("==========================================");
      debugPrint("Sender      : ${transaction.sender}");
      debugPrint("Amount      : ₹${transaction.amount}");
      debugPrint("Type        : ${transaction.type}");
      debugPrint("Mode        : ${transaction.mode}");
      debugPrint("Merchant    : ${transaction.merchantOrPerson}");
      debugPrint("Category    : ${transaction.category}");
      debugPrint("Parsed      : ${transaction.parsed}");

      if (!transaction.parsed) {
        debugPrint("Reason      : ${transaction.parseError}");
      }

      debugPrint("Raw SMS     : ${transaction.rawMessage}");

      if (transaction.parsed) {
        final bool exists = await dbHelper.checkDuplicate(
          transaction.rawMessage,
        );

        if (!exists) {
          await dbHelper.insertTransaction(transaction);
          debugPrint("✅ Saved to SQLite");
        } else {
          debugPrint("⚠ Duplicate skipped");
        }
      }

      debugPrint("==========================================");
      debugPrint("");
    }

    debugPrint("========== END OF SMARTSPEND AI ==========");
  }
}