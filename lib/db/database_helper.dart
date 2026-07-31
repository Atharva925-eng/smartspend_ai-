import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import '../models/transaction.dart';

class DatabaseHelper {
  // Singleton setup
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  DatabaseHelper._internal();
  factory DatabaseHelper() {
    return _instance;
  }

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'smartspend.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        mode TEXT,
        merchantOrPerson TEXT,
        date TEXT NOT NULL,
        rawMessage TEXT UNIQUE,
        category TEXT
      )
    ''');
  }

  // ---------- INSERT ----------
  Future<int> insertTransaction(Transaction t) async {
    final db = await database;
    return await db.insert(
      'transactions',
      t.toMap(),
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  // ---------- GET ALL (sorted newest first) ----------
  Future<List<Transaction>> getAllTransactions() async {
    final db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'transactions',
      orderBy: 'date DESC',
    );
    return rows.map((row) => Transaction.fromMap(row)).toList();
  }

  // ---------- CHECK DUPLICATE (based on amount, merchant, and date) ----------
  Future<bool> checkDuplicate(Transaction t) async {
    final db = await database;

    final List<Map<String, dynamic>> rows = await db.query(
      'transactions',
      where: 'amount = ? AND merchantOrPerson = ? AND date = ?',
      whereArgs: [t.amount, t.merchantOrPerson, t.date.toIso8601String()],
    );

    return rows.isNotEmpty;
  }

  // ---------- TOTALS BY CATEGORY ----------
 // ---------- TOTALS BY CATEGORY (debit/spending only) ----------
  Future<List<Map<String, dynamic>>> getTransactionsByCategory() async {
    final db = await database;
    return await db.rawQuery('''
      SELECT category, SUM(amount) as total
      FROM transactions
      WHERE type = 'debit'
      GROUP BY category
      ORDER BY total DESC
    ''');
  }

  // ---------- TOP MERCHANTS OR PEOPLE ----------
  Future<List<Map<String, dynamic>>> getTopMerchantsOrPeople(String type) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT merchantOrPerson, SUM(amount) as total
      FROM transactions
      WHERE type = ?
      GROUP BY merchantOrPerson
      ORDER BY total DESC
    ''', [type]);
  }
  // ---------- GET AVAILABLE MONTHS (most recent first) ----------
  // Extracts "YYYY-MM" from each date string, removes duplicates, sorts newest first
  Future<List<String>> getAvailableMonths() async {
    final db = await database;
    final result = await db.rawQuery('''
      SELECT DISTINCT substr(date, 1, 7) as yearMonth
      FROM transactions
      ORDER BY yearMonth DESC
    ''');
    return result.map((row) => row['yearMonth'] as String).toList();
  }

  // ---------- GET TRANSACTIONS FOR A SPECIFIC MONTH ----------
  Future<List<Transaction>> getTransactionsForMonth(String yearMonth) async {
    final db = await database;
    final List<Map<String, dynamic>> rows = await db.query(
      'transactions',
      where: "substr(date, 1, 7) = ?",
      whereArgs: [yearMonth],
      orderBy: 'date DESC',
    );
    return rows.map((row) => Transaction.fromMap(row)).toList();
  }

  // ---------- CATEGORY TOTALS FOR A SPECIFIC MONTH (debit only, for pie chart) ----------
  Future<List<Map<String, dynamic>>> getTransactionsByCategoryForMonth(
    String yearMonth,
  ) async {
    final db = await database;
    return await db.rawQuery('''
      SELECT category, SUM(amount) as total
      FROM transactions
      WHERE type = 'debit' AND substr(date, 1, 7) = ?
      GROUP BY category
      ORDER BY total DESC
    ''', [yearMonth]);
  }
// ---------- RESET (for testing/demo only — wipes all data) ----------
  Future<int> resetDatabase() async {
    final db = await database;
    final count = await db.delete('transactions'); // clears all rows, keeps the table structure
    debugPrint('✅ DELETED $count rows from transactions table.');
    return count;
  }

}

