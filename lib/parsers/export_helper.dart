import 'dart:io';

import 'package:excel/excel.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/transaction.dart';

/// Creates PDF and Excel exports from a list of saved transactions.
class ExportHelper {
  /// Builds a PDF report and opens Android's normal share/print sheet.
  static Future<void> exportTransactionsToPdf(
    List<Transaction> transactions,
    String title,
  ) async {
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(title, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 12),
          pw.Text('Generated on ${DateTime.now().toLocal()}'),
          pw.SizedBox(height: 16),
          pw.TableHelper.fromTextArray(
            headers: const ['Date', 'Type', 'Category', 'Merchant', 'Amount'],
            data: transactions
                .map((transaction) => [
                      _dateText(transaction.date),
                      transaction.type,
                      transaction.category,
                      transaction.merchantOrPerson,
                      'Rs. ${transaction.amount.toStringAsFixed(2)}',
                    ])
                .toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.green200),
            cellStyle: const pw.TextStyle(fontSize: 8),
          ),
        ],
      ),
    );

    await Printing.sharePdf(
      bytes: await document.save(),
      filename: '${_safeFileName(title)}.pdf',
    );
  }

  /// Writes an XLSX file into the app documents folder, then lets the user
  /// share or open it with Excel, Google Sheets, Drive, and similar apps.
  static Future<File> exportTransactionsToExcel(
    List<Transaction> transactions,
  ) async {
    final excel = Excel.createExcel();
    final sheet = excel['Transactions'];
    sheet.appendRow([
      TextCellValue('Date'),
      TextCellValue('Type'),
      TextCellValue('Mode'),
      TextCellValue('Category'),
      TextCellValue('Merchant / Person'),
      TextCellValue('Amount'),
    ]);

    for (final transaction in transactions) {
      sheet.appendRow([
        TextCellValue(_dateText(transaction.date)),
        TextCellValue(transaction.type),
        TextCellValue(transaction.mode),
        TextCellValue(transaction.category),
        TextCellValue(transaction.merchantOrPerson),
        DoubleCellValue(transaction.amount),
      ]);
    }

    final bytes = excel.encode();
    if (bytes == null) throw StateError('Could not create the Excel file.');

    final directory = await getApplicationDocumentsDirectory();
    final file = File(path.join(
      directory.path,
      'smartspend_transactions_${DateTime.now().millisecondsSinceEpoch}.xlsx',
    ));
    await file.writeAsBytes(bytes, flush: true);

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: 'SmartSpend AI transactions',
      text: 'Your SmartSpend AI transaction export is attached.',
    );
    return file;
  }

  static String _dateText(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}-${date.month.toString().padLeft(2, '0')}-${date.year}';

  static String _safeFileName(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
}
