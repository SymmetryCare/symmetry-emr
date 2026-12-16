// Plan of Care → Medications: the Print and Download icons. The PDF is built
// here from the list already on screen (no extra API call).
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';
import 'package:symmetry_emr/app/services/text/empty_value.dart';

/// One row of the PDF table.
class MedicationProfileRow {
  final String status; // Existing / New / Changed, or ''
  final String name;
  final String dose;
  final String frequency;
  final String route;
  final String specialInstructions;
  final bool isPrn;
  final bool isHighRisk;
  const MedicationProfileRow({
    required this.status,
    required this.name,
    required this.dose,
    required this.frequency,
    required this.route,
    required this.specialInstructions,
    this.isPrn = false,
    this.isHighRisk = false,
  });
}

class MedicationProfileReport {
  final String patientName;
  final String updatedAt; // already formatted, '' when unknown
  final List<String> allergies;
  final List<MedicationProfileRow> medications;
  const MedicationProfileReport({
    required this.patientName,
    required this.updatedAt,
    required this.allergies,
    required this.medications,
  });

  /// "Medication_Profile_Heather_Sanders.pdf".
  String get fileName {
    final safe = patientName
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return safe.isEmpty ? 'Medication_Profile.pdf' : 'Medication_Profile_$safe.pdf';
  }
}

bool _busy = false;

/// Opens the browser / system print dialog with the medication PDF.
Future<void> printMedicationProfile(BuildContext context, MedicationProfileReport r) =>
    _run(context, r, (bytes) async {
      await Printing.layoutPdf(
        name: r.fileName,
        format: PdfPageFormat.letter,
        onLayout: (_) async => bytes,
      );
    });

/// Saves the medication PDF (a browser download on web).
Future<void> downloadMedicationProfile(BuildContext context, MedicationProfileReport r) =>
    _run(context, r, (bytes) async {
      await Printing.sharePdf(bytes: bytes, filename: r.fileName);
    });

Future<void> _run(BuildContext context, MedicationProfileReport r,
    Future<void> Function(Uint8List bytes) deliver) async {
  if (_busy) return; // a second click while the first PDF is still building
  _busy = true;
  try {
    await deliver(await buildMedicationProfilePdf(r));
  } catch (e, st) {
    debugPrint('[MED-PDF] failed: $e\n$st');
    if (context.mounted) {
      await showDialog(
        context: context,
        builder: (_) => const StatusPopup.error(
            'The medication list could not be turned into a PDF. Please try again.',
            title: "Couldn't create PDF"),
      );
    }
  } finally {
    _busy = false;
  }
}

/// Fira Sans from the app's assets (same font as the screen); falls back to
/// the built-in Helvetica, which only has Latin-1, if they can't be loaded.
Future<pw.ThemeData> _theme() async {
  try {
    final regular = await rootBundle.load('assets/fonts/FiraSans-Regular.ttf');
    final bold = await rootBundle.load('assets/fonts/FiraSans-Bold.ttf');
    return pw.ThemeData.withFont(base: pw.Font.ttf(regular), bold: pw.Font.ttf(bold));
  } catch (_) {
    return pw.ThemeData.withFont(base: pw.Font.helvetica(), bold: pw.Font.helveticaBold());
  }
}

const _blue = PdfColor.fromInt(0xFF1696C8);
const _tint = PdfColor.fromInt(0xFFE6F4FA);
const _ink = PdfColor.fromInt(0xFF2F2F2F);
const _grey = PdfColor.fromInt(0xFF6B6B6B);
const _line = PdfColor.fromInt(0xFFD9D9D9);
const _red = PdfColor.fromInt(0xFFC62828);

String _printedAt(DateTime d) {
  String two(int v) => v.toString().padLeft(2, '0');
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  return '${two(d.month)}/${two(d.day)}/${d.year} ${two(h)}:${two(d.minute)} '
      '${d.hour < 12 ? 'AM' : 'PM'}';
}

@visibleForTesting
Future<Uint8List> buildMedicationProfilePdf(MedicationProfileReport r,
    {DateTime? now, pw.ThemeData? theme}) async {
  final printed = _printedAt(now ?? DateTime.now());
  final doc = pw.Document(title: 'Medication Profile');
  const text = pw.TextStyle(fontSize: 9, color: _ink);
  const small = pw.TextStyle(fontSize: 8, color: _grey);

  pw.Widget nameCell(MedicationProfileRow m) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(m.name, style: text.copyWith(fontWeight: pw.FontWeight.bold)),
          if (m.isPrn || m.isHighRisk)
            pw.Text(
              [if (m.isPrn) 'PRN', if (m.isHighRisk) 'High Risk'].join(' · '),
              style: pw.TextStyle(
                  fontSize: 7.5, color: m.isHighRisk ? _red : _grey),
            ),
        ],
      );

  doc.addPage(pw.MultiPage(
    pageFormat: PdfPageFormat.letter,
    margin: const pw.EdgeInsets.all(32),
    theme: theme ?? await _theme(),
    header: (_) => pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 8),
      margin: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: _blue, width: 1.5))),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.end,
        children: [
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('Medication Profile',
                    style: pw.TextStyle(
                        fontSize: 16, fontWeight: pw.FontWeight.bold, color: _blue)),
                pw.SizedBox(height: 2),
                pw.Text(r.patientName.isEmpty ? 'Patient' : r.patientName,
                    style: pw.TextStyle(
                        fontSize: 11, fontWeight: pw.FontWeight.bold, color: _ink)),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              if (r.updatedAt.isNotEmpty) pw.Text('Updated: ${r.updatedAt}', style: small),
              pw.Text('Printed: $printed', style: small),
            ],
          ),
        ],
      ),
    ),
    footer: (c) => pw.Container(
      alignment: pw.Alignment.centerRight,
      margin: const pw.EdgeInsets.only(top: 8),
      child: pw.Text('Page ${c.pageNumber} of ${c.pagesCount}', style: small),
    ),
    build: (_) => [
      pw.Text('Allergies & Adverse Reactions',
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _ink)),
      pw.SizedBox(height: 4),
      if (r.allergies.isEmpty)
        pw.Text('No allergies recorded', style: text)
      else
        for (final a in r.allergies)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: pw.Text('-  $a', style: text),
          ),
      pw.SizedBox(height: 14),
      pw.Text('Medications',
          style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _ink)),
      pw.SizedBox(height: 6),
      if (r.medications.isEmpty)
        pw.Text('No active medications for this patient.', style: text)
      else
        pw.Table(
          border: const pw.TableBorder(
              horizontalInside: pw.BorderSide(color: _line, width: 0.5),
              bottom: pw.BorderSide(color: _line, width: 0.5)),
          columnWidths: const {
            0: pw.FlexColumnWidth(1.1),
            1: pw.FlexColumnWidth(2.4),
            2: pw.FlexColumnWidth(1.3),
            3: pw.FlexColumnWidth(1.8),
            4: pw.FlexColumnWidth(0.9),
            5: pw.FlexColumnWidth(2.5),
          },
          children: [
            pw.TableRow(
              decoration: const pw.BoxDecoration(color: _tint),
              repeat: true,
              children: [
                for (final h in const [
                  'Status',
                  'Medication',
                  'Dose',
                  'Frequency',
                  'Route',
                  'Special Instructions'
                ])
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                    child: pw.Text(h,
                        style: pw.TextStyle(
                            fontSize: 8.5, fontWeight: pw.FontWeight.bold, color: _ink)),
                  ),
              ],
            ),
            for (final m in r.medications)
              pw.TableRow(
                verticalAlignment: pw.TableCellVerticalAlignment.middle,
                children: [
                  for (final cell in <pw.Widget>[
                    pw.Text(orEmpty(m.status), style: small),
                    nameCell(m),
                    pw.Text(m.dose, style: text),
                    pw.Text(m.frequency, style: text),
                    pw.Text(m.route, style: text),
                    pw.Text(m.specialInstructions, style: text),
                  ])
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 6),
                      child: cell,
                    ),
                ],
              ),
          ],
        ),
    ],
  ));
  return doc.save();
}
