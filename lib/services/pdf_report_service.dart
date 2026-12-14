import 'dart:convert';
import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/farm.dart';
import 'ai_insight_service.dart';

/// Builds a comprehensive PDF or CSV report for one farm (including AI Algal Risk
/// and Prevention Plan) and opens the system share / download sheet.
class PdfReportService {
  static Future<void> exportFarmReport(
    Farm farm, {
    bool includeAiInsights = true,
  }) async {
    final doc = pw.Document();
    final statusColor = PdfColor.fromInt(farm.status.color.toARGB32());
    final forecast = AiInsightService.analyzeFarm(farm);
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
            'AQUACARE+ Water Quality & AI Report',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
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
                    pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
              ),
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: pw.BoxDecoration(
                  color: statusColor,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  farm.status.label.toUpperCase(),
                  style: pw.TextStyle(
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
            'Live Sensor Readings',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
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
          if (includeAiInsights) ...[
            pw.SizedBox(height: 24),
            pw.Text(
              '24h Algal Bloom Forecast & AI Prevention Plan',
              style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Algal Bloom Risk Score: ${forecast.riskPercent}% (${forecast.riskLevel})',
                    style: pw.TextStyle(
                        fontSize: 12, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Key Drivers: ${forecast.primaryDrivers}',
                    style: const pw.TextStyle(
                        fontSize: 10, color: PdfColors.grey800),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),
            for (final action in forecast.actionPlan)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Text(
                  '• [${action.priority}] ${action.title} — ${action.subtitle}',
                  style: const pw.TextStyle(fontSize: 10.5),
                ),
              ),
          ],
        ],
      ),
    );

    final bytes = await doc.save();
    final fileName = '${farm.name.replaceAll(' ', '_')}_Report.pdf';
    await Printing.sharePdf(bytes: bytes, filename: fileName);
  }

  /// Exports sensor readings + algal risk score as a downloadable CSV file.
  static Future<void> exportFarmCsv(Farm farm) async {
    final forecast = AiInsightService.analyzeFarm(farm);
    final now = DateTime.now().toIso8601String();
    final buffer = StringBuffer();

    buffer.writeln('Farm,Status,Algal_Risk_Percent,Timestamp,Parameter,Value,Unit');
    for (final m in farm.metrics) {
      buffer.writeln(
        '"${farm.name}","${farm.status.label}",${forecast.riskPercent},"$now","${m.title}","${m.displayValue}","${m.unit}"',
      );
    }

    final bytes = Uint8List.fromList(utf8.encode(buffer.toString()));
    final fileName = '${farm.name.replaceAll(' ', '_')}_Telemetry.csv';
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