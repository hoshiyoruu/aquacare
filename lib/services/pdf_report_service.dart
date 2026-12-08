import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/farm.dart';

/// Builds a PDF report for one farm and opens the share / save sheet.
class PdfReportService {
  static Future<void> exportFarmReport(Farm farm) async {
    final doc = pw.Document();
    final statusColor = PdfColor.fromInt(farm.status.color.toARGB32());
    final now = DateTime.now();
    final generated =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Text(
            'AQUACARE+ Farm Report',
            style: const pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text('Generated: $generated',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
          pw.Divider(height: 24),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                farm.name,
                style:
                    const pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
              ),
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: pw.BoxDecoration(
                  color: statusColor,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  farm.status.label,
                  style: const pw.TextStyle(
                    color: PdfColors.white,
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Text(farm.status.message, style: const pw.TextStyle(fontSize: 11)),
          pw.SizedBox(height: 20),
          pw.Text(
            'Live Parameters',
            style: const pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400),
            columnWidths: {
              0: const pw.FlexColumnWidth(3),
              1: const pw.FlexColumnWidth(2),
              2: const pw.FlexColumnWidth(2),
            },
            children: [
              _row(['Parameter', 'Value', 'Unit'], header: true),
              for (final m in farm.metrics)
                _row([m.title, m.displayValue, m.unit]),
            ],
          ),
        ],
      ),
    );

    final bytes = await doc.save();
    final fileName = '${farm.name.replaceAll(' ', '_')}_report.pdf';
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  static pw.TableRow _row(List<String> cells, {bool header = false}) {
    return pw.TableRow(
      decoration: header
          ? const pw.BoxDecoration(color: PdfColors.grey200)
          : null,
      children: [
        for (final c in cells)
          pw.Padding(
            padding: const pw.EdgeInsets.all(6),
            child: pw.Text(
              c,
              style: pw.TextStyle(
                fontSize: 11,
                fontWeight: header ? pw.FontWeight.bold : pw.FontWeight.normal,
              ),
            ),
          ),
      ],
    );
  }
}