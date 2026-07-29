import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../parsers/sms_reader.dart';
import 'dashboard_screen.dart';
import '../models/transaction.dart';
import 'package:permission_handler/permission_handler.dart';

class TestDbScreen extends StatefulWidget {
  const TestDbScreen({super.key});

  @override
  State<TestDbScreen> createState() => _TestDbScreenState();
}

class _TestDbScreenState extends State<TestDbScreen> {
  final SmsReader _smsReader = SmsReader();
  final DatabaseHelper _dbHelper = DatabaseHelper();

  bool _isLoading = false;
  String _status = "Not run yet";

  Future<void> _requestPermission() async {
    final status = await Permission.sms.request();
    setState(() {
      _status = "SMS permission status: $status";
    });
    debugPrint("SMS permission status: $status");
  }

  Future<void> _runFullTest() async {
    setState(() {
      _isLoading = true;
      _status = "Reading SMS and saving to database...";
    });

    // Step 1: Read + parse + categorize + save (all handled inside this call)
    await _smsReader.printInboxMessages();

    // Step 2: Read everything back out of SQLite
    final List<Transaction> allTransactions =
        await _dbHelper.getAllTransactions();

    // Step 3: Print each saved row to console
    debugPrint("");
    debugPrint("========== DATABASE CONTENTS ==========");
    debugPrint("Total rows in database: ${allTransactions.length}");
    debugPrint("");

    for (final t in allTransactions) {
      debugPrint("----------------------------------------");
      debugPrint("Amount   : ₹${t.amount}");
      debugPrint("Type     : ${t.type}");
      debugPrint("Mode     : ${t.mode}");
      debugPrint("Merchant : ${t.merchantOrPerson}");
      debugPrint("Category : ${t.category}");
      debugPrint("Date     : ${t.date}");
      debugPrint("----------------------------------------");
    }

    debugPrint("========== END DATABASE CONTENTS ==========");
    debugPrint("");

    setState(() {
      _isLoading = false;
      _status =
          "Done. ${allTransactions.length} total transactions in database.\nCheck console for full details.";
    });
  }

  Future<void> _resetDatabase() async {
    setState(() {
      _isLoading = true;
      _status = "Clearing database...";
    });

    await _dbHelper.resetDatabase();

    debugPrint("🗑 Database reset — all rows deleted.");

    setState(() {
      _isLoading = false;
      _status = "Database cleared. Tap 'Read SMS + Save + Verify' to start fresh.";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Phase 5 - DB Test")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ElevatedButton(
                onPressed: _requestPermission,
                child: const Text("Request SMS Permission"),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _isLoading ? null : _runFullTest,
                child: _isLoading
                    ? const CircularProgressIndicator()
                    : const Text("Read SMS + Save + Verify"),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _isLoading ? null : _resetDatabase,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text("Reset Database (Clear All)"),
              ),
              const SizedBox(height: 24),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const DashboardScreen()),
                  );
                },
                child: const Text("View Dashboard"),
              ),
              Text(
                _status,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }
}