import 'dart:io';
import 'package:excel/excel.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../local/models/local_entry_model.dart';
import '../local/models/local_pricing_model.dart';
import '../local/models/local_session_model.dart';

@lazySingleton
class ExportService {
  final _currencyFormat = NumberFormat.currency(locale: 'en_IN', symbol: 'Rs. ');

  /// Generates a print-quality A4 PDF session invoice grouped by log classification.
  Future<File> generatePdf(
    LocalSessionModel session,
    List<LocalEntryModel> entries,
    LocalPricingModel pricing,
    String? userEmail,
  ) async {
    final pdfDocument = pw.Document();

    // Group entries by classification
    final grouped = <String, List<LocalEntryModel>>{};
    for (final entry in entries) {
      grouped.putIfAbsent(entry.logClass, () => []).add(entry);
    }

    final dateFormat = DateFormat('dd MMM yyyy');
    final dateStr = dateFormat.format(DateTime.fromMillisecondsSinceEpoch(session.createdAt));
    final timeFormat = DateFormat('yyyyMMdd_HHmm');
    final timeStr = timeFormat.format(DateTime.fromMillisecondsSinceEpoch(session.createdAt));

    pdfDocument.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) => [
          // Header Invoice Brand
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('CFT Calculator - Session Invoice', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18, color: PdfColors.blue800)),
                pw.Text('Date: $dateStr', style: const pw.TextStyle(fontSize: 10)),
              ],
            ),
          ),
          pw.SizedBox(height: 12),
          pw.Text('Session Title: ${session.title}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
          pw.Text('Operator Email: ${userEmail ?? 'Offline Operator'}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.SizedBox(height: 20),

          // Section 1 - Grouped Entries Details
          pw.Text('1. Log Measurements Grid', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13, color: PdfColors.blue800)),
          pw.SizedBox(height: 8),
          ...grouped.keys.map((className) {
            final classEntries = grouped[className]!;
            final classCFT = classEntries.fold(0.0, (double sum, item) => sum + item.cft);

            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                pw.Container(
                  color: PdfColors.grey200,
                  padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: pw.Text(
                    '$className — ${classEntries.length} logs — ${classCFT.toStringAsFixed(2)} CFT',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9),
                  ),
                ),
                pw.TableHelper.fromTextArray(
                  context: context,
                  border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 8),
                  cellStyle: const pw.TextStyle(fontSize: 8),
                  headers: ['#', 'Length (ft)', 'Circumference (in)', 'CFT Volume'],
                  data: classEntries.map((e) => [
                    '${e.rowNumber}',
                    '${e.lengthFeet}',
                    '${e.circumferenceInches}',
                    e.cft.toStringAsFixed(4),
                  ]).toList(),
                ),
                pw.SizedBox(height: 10),
              ],
            );
          }),

          pw.SizedBox(height: 20),

          // Section 2 - Pricing subtotal and final totals
          pw.Text('2. Pricing Config & Calculations', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 13, color: PdfColors.blue800)),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            context: context,
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            headers: ['Class Name', 'Total Volume', 'Rate per CFT', 'Subtotal'],
            data: [
              ...grouped.keys.map((className) {
                final classEntries = grouped[className]!;
                final totalCFT = classEntries.fold(0.0, (double sum, item) => sum + item.cft);
                double rate = 0.0;
                if (className == 'classA') rate = pricing.classARate;
                if (className == 'classB') rate = pricing.classBRate;
                if (className == 'secondClass') rate = pricing.secondClassRate;
                if (className == 'thirdClass') rate = pricing.thirdClassRate;
                final sub = totalCFT * rate;

                return [
                  className,
                  '${totalCFT.toStringAsFixed(2)} CFT',
                  _currencyFormat.format(rate),
                  _currencyFormat.format(sub),
                ];
              }),
              ['Calculated Subtotal', '', '', _currencyFormat.format(pricing.totalAmount)],
              ['Deductions / Discount', '', '', '- ${_currencyFormat.format(pricing.deductionAmount)}'],
              ['FINAL INVOICE TOTAL', '', '', _currencyFormat.format(pricing.finalTotal)],
            ],
          ),

          if (pricing.deductionComment != null && pricing.deductionComment!.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            pw.Text('Deduction remarks: ${pricing.deductionComment}', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
          ],

          pw.SizedBox(height: 40),

          // Section 3 - Branded footer
          pw.Divider(color: PdfColors.grey400),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Generated by CFT Calculator Match Factory Logger', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey500)),
              pw.Text('Print Datetime: ${DateTime.now().toLocal()}', style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey500)),
            ],
          ),
        ],
      ),
    );

    // Save File on Documents folder
    final appDocDir = await getApplicationDocumentsDirectory();
    final sanitizedTitle = session.title.replaceAll(RegExp(r'[^\w\s\-]'), '_').replaceAll(' ', '_');
    final fileName = 'CFT_${sanitizedTitle}_$timeStr.pdf';
    final file = File('${appDocDir.path}/$fileName');
    await file.writeAsBytes(await pdfDocument.save());
    return file;
  }

  /// Generates a two-sheet styled Excel document offline.
  Future<File> generateExcel(
    LocalSessionModel session,
    List<LocalEntryModel> entries,
    LocalPricingModel pricing,
  ) async {
    final excel = Excel.createExcel();

    // Sheet 1: Entries
    final entriesSheetName = 'Entries';
    excel.rename(excel.tables.keys.first, entriesSheetName);
    final sheet1 = excel[entriesSheetName];

    final headerStyle = CellStyle(
      backgroundColorHex: '#1B6CA8',
      fontColorHex: '#FFFFFF',
      bold: true,
      horizontalAlign: HorizontalAlign.Left,
    );

    // Append headers to Sheet 1
    sheet1.appendRow([
      TextCellValue('Row #'),
      TextCellValue('Length (ft)'),
      TextCellValue('Circumference (in)'),
      TextCellValue('CFT Volume'),
      TextCellValue('Class'),
      TextCellValue('Class Overridden'),
      TextCellValue('Created At'),
    ]);

    for (var col = 0; col < 7; col++) {
      sheet1.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0)).cellStyle = headerStyle;
    }

    // Append log entry rows
    for (final entry in entries) {
      sheet1.appendRow([
        IntCellValue(entry.rowNumber),
        DoubleCellValue(entry.lengthFeet),
        DoubleCellValue(entry.circumferenceInches),
        DoubleCellValue(entry.cft),
        TextCellValue(entry.logClass),
        TextCellValue(entry.isClassOverridden ? 'YES' : 'NO'),
        TextCellValue(DateTime.fromMillisecondsSinceEpoch(entry.createdAt).toIso8601String()),
      ]);
    }

    // Sheet 2: Pricing summary
    final pricingSheetName = 'Pricing';
    final sheet2 = excel[pricingSheetName];

    sheet2.appendRow([
      TextCellValue('Log Class Name'),
      TextCellValue('CFT Rate (INR)'),
      TextCellValue('Calculated Subtotal (INR)'),
    ]);

    for (var col = 0; col < 3; col++) {
      sheet2.cell(CellIndex.indexByColumnRow(columnIndex: col, rowIndex: 0)).cellStyle = headerStyle;
    }

    // Append pricing rows per class
    final classes = ['classA', 'classB', 'secondClass', 'thirdClass'];
    for (final className in classes) {
      double rate = 0.0;
      double cft = entries.where((e) => e.logClass == className).fold(0.0, (sum, e) => sum + e.cft);
      if (className == 'classA') rate = pricing.classARate;
      if (className == 'classB') rate = pricing.classBRate;
      if (className == 'secondClass') rate = pricing.secondClassRate;
      if (className == 'thirdClass') rate = pricing.thirdClassRate;

      sheet2.appendRow([
        TextCellValue(className),
        DoubleCellValue(rate),
        DoubleCellValue(cft * rate),
      ]);
    }

    sheet2.appendRow([TextCellValue('')]);
    sheet2.appendRow([TextCellValue('Calculated Subtotal'), TextCellValue(''), DoubleCellValue(pricing.totalAmount)]);
    sheet2.appendRow([TextCellValue('Deduction Amount'), TextCellValue(''), DoubleCellValue(-pricing.deductionAmount)]);
    sheet2.appendRow([TextCellValue('FINAL TOTAL'), TextCellValue(''), DoubleCellValue(pricing.finalTotal)]);

    sheet2.cell(CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 7)).cellStyle = CellStyle(bold: true);
    sheet2.cell(CellIndex.indexByColumnRow(columnIndex: 2, rowIndex: 7)).cellStyle = CellStyle(bold: true);

    // Save File
    final appDocDir = await getApplicationDocumentsDirectory();
    final timeFormat = DateFormat('yyyyMMdd_HHmm');
    final timeStr = timeFormat.format(DateTime.fromMillisecondsSinceEpoch(session.createdAt));
    final sanitizedTitle = session.title.replaceAll(RegExp(r'[^\w\s\-]'), '_').replaceAll(' ', '_');
    final fileName = 'CFT_${sanitizedTitle}_$timeStr.xlsx';

    final file = File('${appDocDir.path}/$fileName');
    final fileBytes = excel.save();
    if (fileBytes != null) {
      await file.writeAsBytes(fileBytes);
    }
    return file;
  }

  /// Native system sharing of exported sheets.
  Future<void> shareFile(File file, String subject) async {
    final xFile = XFile(file.path);
    await Share.shareXFiles([xFile], subject: subject);
  }
}
