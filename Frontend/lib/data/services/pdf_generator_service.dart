import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../models/student.dart';

class PdfGeneratorService {
  static Future<Uint8List> generateSessionReportPdf({
    required String batchId,
    required String sessionId,
    required List<Student> students,
  }) async {
    final pdf = pw.Document();

    final totalStudents = students.length;
    final contactedStudents = students.where((s) => s.status == 'done').length;

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            // Header
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Sandip University - Attendance Summary Report',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColor.fromHex('#002B49'),
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Batch ID: $batchId | Session ID: $sessionId',
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                  ],
                ),
                pw.Text(
                  DateTime.now().toString().split('.')[0],
                  style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                ),
              ],
            ),
            pw.Divider(thickness: 1, color: PdfColors.grey400),
            pw.SizedBox(height: 12),

            // Summary Stats Box
            pw.Container(
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.circular(6),
                border: pw.Border.all(color: PdfColors.grey300),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Column(
                    children: [
                      pw.Text('Total Students (<75%)', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.SizedBox(height: 2),
                      pw.Text('$totalStudents', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.blue800)),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text('Contacted / Resolved', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.SizedBox(height: 2),
                      pw.Text('$contactedStudents', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.green800)),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Text('Pending', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
                      pw.SizedBox(height: 2),
                      pw.Text('${totalStudents - contactedStudents}', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: PdfColors.amber800)),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Table of Students
            pw.TableHelper.fromTextArray(
              headers: ['PRN', 'Name', 'Overall %', 'Status', 'Remark'],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 10,
              ),
              headerDecoration: pw.BoxDecoration(color: PdfColor.fromHex('#002B49')),
              cellHeight: 24,
              cellStyle: const pw.TextStyle(fontSize: 9),
              cellAlignment: pw.Alignment.centerLeft,
              data: students.map((student) {
                return [
                  student.prn,
                  student.name,
                  '${student.overallPercent.toStringAsFixed(1)}%',
                  student.status.toUpperCase(),
                  student.remark ?? '-',
                ];
              }).toList(),
            ),
          ];
        },
      ),
    );

    return pdf.save();
  }
}
