import 'package:flutter/foundation.dart';

import 'models/transaction.dart';
import 'parsers/transaction_parser.dart';

void runTransactionParserTest() {
  final parser = TransactionParser();

  final testMessages = [
    {
      "sender": "VM-HDFCBK",
      "message":
          "Rs.550 debited from A/c XX1234 via UPI to Amazon on 03-07-26",
    },
    {
      "sender": "AD-SBIINB",
      "message":
          "Rs.2000 credited to A/c XX5678 from Ramesh Kumar via UPI",
    },
    {
      "sender": "BOI",
      "message":
          "Rs.35.00 debited A/cXX0625 and credited to Mr PRATHAMESH RAVINDRA KALE1 via UPI Ref No 551542073884 on 29May25.",
    },
    {
      "sender": "ICICI",
      "message":
          "Your account has been debited by Rs.899 using Debit Card at DMART",
    },
    {
      "sender": "PAYTM",
      "message": "Paid Rs.150 to Swiggy via UPI",
    },
    {
      "sender": "PHONEPE",
      "message": "Received Rs.750 from Rahul Sharma via UPI",
    },
    {
      "sender": "AXIS",
      "message": "Rs.4500 transferred to Amazon Pay via UPI",
    },
    {
      "sender": "OTP",
      "message": "Your OTP is 456123",
    },
    {
      "sender": "AIRTEL",
      "message": "Recharge successful",
    },
    {
      "sender": "PROMO",
      "message": "Congratulations! You have won a lucky draw.",
    },
  ];

  for (final sms in testMessages) {
    final Transaction tx = parser.parseTransactionSms(
      sms["sender"]!,
      sms["message"]!,
    );

    debugPrint("--------------------------------");
    debugPrint("Sender      : ${tx.sender}");
    debugPrint("Amount      : ₹${tx.amount}");
    debugPrint("Type        : ${tx.type}");
    debugPrint("Mode        : ${tx.mode}");
    debugPrint("Merchant    : ${tx.merchantOrPerson}");
    debugPrint("Category    : ${tx.category}");
    debugPrint("Parsed      : ${tx.parsed}");
    debugPrint("--------------------------------");
  }
}