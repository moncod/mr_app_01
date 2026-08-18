import 'dart:io';
import 'package:csv/csv.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../models/expense.dart';
import '../models/expense_category.dart';

/// Handles PDF and CSV export + native share sheet.
class ExportService {
  ExportService._();

  // ── Public API ────────────────────────────────────────────────────────────────

  /// Generates a PDF report and opens the native share sheet.
  static Future<void> exportPdf({
    required List<Expense> expenses,
    required String periodLabel,
  }) async {
    final file = await _buildPdf(expenses: expenses, periodLabel: periodLabel);
    await _share(file, 'expense_report.pdf', 'application/pdf');
  }

  /// Generates a CSV file and opens the native share sheet.
  static Future<void> exportCsv({
    required List<Expense> expenses,
    required String periodLabel,
  }) async {
    final file = await _buildCsv(expenses: expenses);
    await _share(file, 'expense_report.csv', 'text/csv');
  }

  // ── PDF Builder ───────────────────────────────────────────────────────────────

  static Future<File> _buildPdf({
    required List<Expense> expenses,
    required String periodLabel,
  }) async {
    final doc = pw.Document();

    // Load a font that supports the full Latin character set
    final fontData = await rootBundle.load('assets/fonts/Poppins-Regular.ttf');
    final boldFontData = await rootBundle.load('assets/fonts/Poppins-SemiBold.ttf');
    final ttf = pw.Font.ttf(fontData);
    final ttfBold = pw.Font.ttf(boldFontData);

    final primaryColor = PdfColor.fromHex('#6C63FF');
    final lightBg = PdfColor.fromHex('#F8F9FE');
    final headerBg = PdfColor.fromHex('#6C63FF');
    final rowAlt = PdfColor.fromHex('#F0F0F8');

    final total = expenses.fold(0.0, (sum, e) => sum + e.amount);
    final categoryTotals = _categoryTotals(expenses);
    final now = DateTime.now();
    final dateStr = DateFormat('MMMM dd, yyyy').format(now);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: ttf, bold: ttfBold),
        header: (context) => _pdfHeader(
          periodLabel: periodLabel,
          dateStr: dateStr,
          primaryColor: primaryColor,
          ttfBold: ttfBold,
        ),
        footer: (context) => _pdfFooter(
          context: context,
          ttf: ttf,
          primaryColor: primaryColor,
        ),
        build: (context) => [
          pw.SizedBox(height: 16),
          // ── Summary row ──────────────────────────────────────────────────────
          _pdfSummaryRow(
            total: total,
            count: expenses.length,
            primaryColor: primaryColor,
            lightBg: lightBg,
            ttf: ttf,
            ttfBold: ttfBold,
          ),
          pw.SizedBox(height: 20),
          // ── Category breakdown ───────────────────────────────────────────────
          if (categoryTotals.isNotEmpty) ...[
            _pdfSectionTitle('Spending by Category', ttfBold, primaryColor),
            pw.SizedBox(height: 8),
            _pdfCategoryTable(
              categoryTotals: categoryTotals,
              total: total,
              ttf: ttf,
              ttfBold: ttfBold,
              headerBg: headerBg,
              rowAlt: rowAlt,
            ),
            pw.SizedBox(height: 20),
          ],
          // ── Transactions table ───────────────────────────────────────────────
          _pdfSectionTitle('Transaction History', ttfBold, primaryColor),
          pw.SizedBox(height: 8),
          if (expenses.isEmpty)
            pw.Text('No transactions found.',
                style: pw.TextStyle(font: ttf, fontSize: 11,
                    color: PdfColors.grey600))
          else
            _pdfTransactionTable(
              expenses: expenses,
              ttf: ttf,
              ttfBold: ttfBold,
              headerBg: headerBg,
              rowAlt: rowAlt,
            ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/expense_report.pdf');
    await file.writeAsBytes(await doc.save());
    return file;
  }

  // ── PDF Widgets ───────────────────────────────────────────────────────────────

  static pw.Widget _pdfHeader({
    required String periodLabel,
    required String dateStr,
    required PdfColor primaryColor,
    required pw.Font ttfBold,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 1),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'Expense Report',
                style: pw.TextStyle(
                  font: ttfBold,
                  fontSize: 20,
                  color: primaryColor,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Period: $periodLabel',
                style: pw.TextStyle(
                  fontSize: 11,
                  color: PdfColors.grey600,
                ),
              ),
            ],
          ),
          pw.Text(
            'Generated: $dateStr',
            style: pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
          ),
        ],
      ),
    );
  }

  static pw.Widget _pdfFooter({
    required pw.Context context,
    required pw.Font ttf,
    required PdfColor primaryColor,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Expense Tracker App',
            style: pw.TextStyle(font: ttf, fontSize: 9, color: PdfColors.grey500),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: pw.TextStyle(font: ttf, fontSize: 9, color: PdfColors.grey500),
          ),
        ],
      ),
    );
  }

  static pw.Widget _pdfSummaryRow({
    required double total,
    required int count,
    required PdfColor primaryColor,
    required PdfColor lightBg,
    required pw.Font ttf,
    required pw.Font ttfBold,
  }) {
    return pw.Row(
      children: [
        _pdfSummaryCard(
          label: 'Total Expenses',
          value: _formatCurrency(total),
          color: primaryColor,
          ttf: ttf,
          ttfBold: ttfBold,
        ),
        pw.SizedBox(width: 12),
        _pdfSummaryCard(
          label: 'Transactions',
          value: '$count',
          color: PdfColor.fromHex('#06D6A0'),
          ttf: ttf,
          ttfBold: ttfBold,
        ),
        pw.SizedBox(width: 12),
        _pdfSummaryCard(
          label: 'Average',
          value: count > 0 ? _formatCurrency(total / count) : '\$0',
          color: PdfColor.fromHex('#FF9F1C'),
          ttf: ttf,
          ttfBold: ttfBold,
        ),
      ],
    );
  }

  static pw.Widget _pdfSummaryCard({
    required String label,
    required String value,
    required PdfColor color,
    required pw.Font ttf,
    required pw.Font ttfBold,
  }) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: PdfColor(color.red, color.green, color.blue, 0.08),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          border: pw.Border.all(
            color: PdfColor(color.red, color.green, color.blue, 0.3),
            width: 0.5,
          ),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label,
                style: pw.TextStyle(font: ttf, fontSize: 9,
                    color: PdfColors.grey600)),
            pw.SizedBox(height: 4),
            pw.Text(value,
                style: pw.TextStyle(font: ttfBold, fontSize: 14, color: color)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _pdfSectionTitle(
      String title, pw.Font ttfBold, PdfColor primaryColor) {
    return pw.Text(
      title,
      style: pw.TextStyle(font: ttfBold, fontSize: 13, color: primaryColor),
    );
  }

  static pw.Widget _pdfCategoryTable({
    required Map<ExpenseCategory, double> categoryTotals,
    required double total,
    required pw.Font ttf,
    required pw.Font ttfBold,
    required PdfColor headerBg,
    required PdfColor rowAlt,
  }) {
    final entries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey200, width: 0.5),
      columnWidths: {
        0: const pw.FlexColumnWidth(3),
        1: const pw.FlexColumnWidth(2),
        2: const pw.FlexColumnWidth(1.5),
      },
      children: [
        // Header
        pw.TableRow(
          decoration: pw.BoxDecoration(color: headerBg),
          children: [
            _pdfCell('Category', ttfBold, PdfColors.white, isHeader: true),
            _pdfCell('Amount', ttfBold, PdfColors.white, isHeader: true),
            _pdfCell('%', ttfBold, PdfColors.white, isHeader: true),
          ],
        ),
        // Rows
        ...entries.asMap().entries.map((mapEntry) {
          final i = mapEntry.key;
          final entry = mapEntry.value;
          final pct = total > 0 ? (entry.value / total * 100) : 0.0;
          final bg = i.isOdd ? rowAlt : PdfColors.white;
          return pw.TableRow(
            decoration: pw.BoxDecoration(color: bg),
            children: [
              _pdfCell(entry.key.label, ttf, PdfColors.grey800),
              _pdfCell(_formatCurrency(entry.value), ttf, PdfColors.grey800),
              _pdfCell('${pct.toStringAsFixed(1)}%', ttf, PdfColors.grey600),
            ],
          );
        }),
      ],
    );
  }

  static pw.Widget _pdfTransactionTable({
    required List<Expense> expenses,
    required pw.Font ttf,
    required pw.Font ttfBold,
    required PdfColor headerBg,
    required PdfColor rowAlt,
  }) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey200, width: 0.5),
      columnWidths: {
        0: const pw.FlexColumnWidth(1.8),
        1: const pw.FlexColumnWidth(3),
        2: const pw.FlexColumnWidth(2),
        3: const pw.FlexColumnWidth(1.8),
      },
      children: [
        // Header
        pw.TableRow(
          decoration: pw.BoxDecoration(color: headerBg),
          children: [
            _pdfCell('Date', ttfBold, PdfColors.white, isHeader: true),
            _pdfCell('Title', ttfBold, PdfColors.white, isHeader: true),
            _pdfCell('Category', ttfBold, PdfColors.white, isHeader: true),
            _pdfCell('Amount', ttfBold, PdfColors.white, isHeader: true),
          ],
        ),
        // Rows
        ...expenses.asMap().entries.map((entry) {
          final i = entry.key;
          final e = entry.value;
          final bg = i.isOdd ? rowAlt : PdfColors.white;
          return pw.TableRow(
            decoration: pw.BoxDecoration(color: bg),
            children: [
              _pdfCell(DateFormat('MMM dd, yyyy').format(e.date), ttf,
                  PdfColors.grey700),
              _pdfCell(e.title, ttf, PdfColors.grey800),
              _pdfCell(e.category.label, ttf, PdfColors.grey700),
              _pdfCell(_formatCurrency(e.amount), ttfBold,
                  PdfColor.fromHex('#FF6B6B')),
            ],
          );
        }),
      ],
    );
  }

  static pw.Widget _pdfCell(
    String text,
    pw.Font font,
    PdfColor color, {
    bool isHeader = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          font: font,
          fontSize: isHeader ? 10 : 9,
          color: color,
        ),
      ),
    );
  }

  // ── CSV Builder ───────────────────────────────────────────────────────────────

  static Future<File> _buildCsv({required List<Expense> expenses}) async {
    final rows = <List<dynamic>>[
      // Header row
      ['Date', 'Title', 'Category', 'Amount', 'Note'],
      // Data rows
      ...expenses.map((e) => [
            DateFormat('yyyy-MM-dd').format(e.date),
            e.title,
            e.category.label,
            e.amount.toStringAsFixed(2),
            e.note ?? '',
          ]),
    ];

    final csvString = const CsvEncoder().convert(rows);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/expense_report.csv');
    await file.writeAsString(csvString);
    return file;
  }

  // ── Share ─────────────────────────────────────────────────────────────────────

  static Future<void> _share(
      File file, String fileName, String mimeType) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType: mimeType,
            name: fileName,
          ),
        ],
        subject: 'Expense Report',
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────────

  static Map<ExpenseCategory, double> _categoryTotals(List<Expense> expenses) {
    final Map<ExpenseCategory, double> totals = {};
    for (final e in expenses) {
      totals[e.category] = (totals[e.category] ?? 0.0) + e.amount;
    }
    return totals;
  }

  static String _formatCurrency(double amount) {
    final f = NumberFormat.currency(symbol: '\$', decimalDigits: 2);
    return f.format(amount);
  }
}
