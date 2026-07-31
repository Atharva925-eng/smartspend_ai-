import 'package:flutter/foundation.dart';
import 'transaction_parser.dart';

class TestSmsData {
  static const List<Map<String, dynamic>> fakeMessages = [
    {
      'sender': 'VM-HDFCBK',
      'body': 'Rs.500.00 debited from a/c **1234 on 30-07-26 to SWIGGY via UPI (Ref: 1234567890).',
      'timestamp': 1785375000000, // 30-07-26 14:00 (approx)
    },
    {
      'sender': 'AD-ICICIB',
      'body': 'Acct XX4567 debited with INR 2,450.00 on 31-07-26. Sent to Amazon. Available Bal: INR 10,000.00.',
      'timestamp': 1785461400000, // 31-07-26 14:00
    },
    {
      'sender': 'BX-SBIBNK',
      'body': 'Your a/c no. XXXXXXXX8901 is credited by Rs.10,000.00 on 28-07-26 by salary received from Tech Corp. Bal: Rs.20,000.00',
      'timestamp': 1785195000000, // 28-07-26 12:00
    },
    {
      'sender': 'VK-AXISBK',
      'body': 'UPI/3143567890/Rahul Kumar/AxisBank/Paid for dinner. INR 1,200.00 debited from A/c no. XX9999.',
      'timestamp': 1785285000000, // 29-07-26 13:00
    },
    {
      'sender': 'JD-PAYTM',
      'body': 'Paid Rs 150 to Zomato using Paytm UPI. UPI Ref: 314456.',
      'timestamp': 1785198600000, // 28-07-26 13:00
    },
    {
      'sender': 'AD-HDFCBK',
      'body': 'Pre-approved personal loan offer! Get Rs 5 Lakh instantly. T&C Apply.',
      'timestamp': 1785465000000, // 31-07-26 15:00
    },
  ];

  static void runTest() {
    final parser = TransactionParser();
    for (final msg in fakeMessages) {
      final tx = parser.parseTransactionSms(
        msg['sender'] as String,
        msg['body'] as String,
        smsTimestampMs: msg['timestamp'] as int?,
      );
      debugPrint('--- TEST RESULT ---');
      debugPrint('Sender: \${tx.sender}');
      debugPrint('Amount: \${tx.amount}');
      debugPrint('Type: \${tx.type}');
      debugPrint('Merchant: \${tx.merchantOrPerson}');
      debugPrint('Category: \${tx.category}');
      debugPrint('Date: \${tx.date}');
      debugPrint('Parsed: \${tx.parsed}');
      if (!tx.parsed) debugPrint('Error: \${tx.parseError}');
      debugPrint('-------------------');
    }
  }
}
