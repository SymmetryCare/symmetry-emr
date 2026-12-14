import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_medications/medication_profile_pdf.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const report = MedicationProfileReport(
    patientName: 'Heather Sanders',
    updatedAt: '12/12/2026 | 4:41PM',
    allergies: ['Penicillin - Hives'],
    medications: [
      MedicationProfileRow(
          status: 'Existing',
          name: 'Atorvastatin',
          dose: '40 mg',
          frequency: 'Once daily at bedtime',
          route: 'PO',
          specialInstructions: 'n/a'),
      MedicationProfileRow(
          status: 'New',
          name: 'Warfarin',
          dose: '5 mg',
          frequency: 'Once daily',
          route: 'PO',
          specialInstructions: 'Check INR weekly',
          isHighRisk: true,
          isPrn: true),
    ],
  );

  test('file name uses the patient name', () {
    expect(report.fileName, 'Medication_Profile_Heather_Sanders.pdf');
    const blank = MedicationProfileReport(
        patientName: ' ', updatedAt: '', allergies: [], medications: []);
    expect(blank.fileName, 'Medication_Profile.pdf');
  });

  test('builds a PDF with the bundled Fira font', () async {
    final bytes = await buildMedicationProfilePdf(report, now: DateTime(2026, 12, 12, 16, 41));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });

  test('builds with Helvetica and an empty list', () async {
    const empty = MedicationProfileReport(
        patientName: '', updatedAt: '', allergies: [], medications: []);
    final bytes = await buildMedicationProfilePdf(empty,
        theme: pw.ThemeData.withFont(
            base: pw.Font.helvetica(), bold: pw.Font.helveticaBold()));
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
  });

  test('a long list spans pages', () async {
    final many = MedicationProfileReport(
      patientName: 'A B',
      updatedAt: '',
      allergies: const [],
      medications: [
        for (var i = 0; i < 80; i++)
          MedicationProfileRow(
              status: 'Existing',
              name: 'Medication $i',
              dose: '1 mg',
              frequency: 'Daily',
              route: 'PO',
              specialInstructions: 'n/a'),
      ],
    );
    final bytes = await buildMedicationProfilePdf(many);
    final pages = RegExp(r'/Type\s*/Page[^s]').allMatches(String.fromCharCodes(bytes)).length;
    expect(pages, greaterThan(1));
  });
}
