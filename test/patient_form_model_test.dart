import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/data/patient_form_data.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/model/patient_form_model.dart';

void main() {
  test('keeps saved section IDs and metadata from the selected form', () {
    final details = PatientByPtIdFormModel(
      patientFormId: 42,
      formId: 7,
      formName: 'Correction form',
      patientId: 5,
      chartId: 3,
      episodeId: 1,
      status: 'needs_correction',
      faceToFace: null,
      createdAt: '',
      updatedAt: '',
      assignedTo: AssignedTo(
        clinician: Clinician(
          staffId: 0,
          name: '',
          imgurl: '',
          color: '',
          abbreviation: '',
        ),
        qa: StaffMember(staffId: 0, name: '', color: '', abbreviation: ''),
        coder: StaffMember(staffId: 0, name: '', color: '', abbreviation: ''),
      ),
      statusHistory: [],
      subForms: [
        SubFormList(
            id: 10,
            subFormId: 20,
            subFormName: 'History',
            isFilled: true,
            comment_count: 2),
        SubFormList(
            id: 0,
            subFormId: 21,
            subFormName: 'Assessment',
            isFilled: false,
            comment_count: 1),
        SubFormList(
            id: 0,
            subFormId: 0,
            subFormName: '',
            isFilled: false,
            comment_count: 0),
      ],
      referralData: PatientFormReferralData(
        patientId: 5,
        patientFirstname: '',
        patientLastname: '',
        patientDob: '',
        patientGenderId: 0,
        patientPhone: '',
        patientAddress: '',
        patientImageUrl: '',
        patientChartNo: 3,
      ),
    );

    final form = PatientForm.fromDetails(details, patientFormId: 42);

    expect(form.subForms.map((section) => section.subFormID), [10, 21]);
    expect(form.subForms.map((section) => section.patientFormID), [42, 42]);
    expect(form.subForms.first.fillStatus, isTrue);
    expect(form.subForms.first.commentCount, 2);
  });

  test('only recovers chart sections for the same saved form', () {
    PatientForm form(int id, List<PatientSubForm> sections) => PatientForm(
          formID: id,
          formName: '',
          fillStatus: '',
          subForms: sections,
        );
    PatientSubForm section(int id, int recordId) => PatientSubForm(
          formID: 7,
          subFormID: id,
          subFormName: '',
          patientFormID: recordId,
          fillStatus: true,
          commentCount: 0,
        );
    final selected = form(7, []);
    final saved = section(11, 42);
    final chart = [
      form(8, [section(10, 42)]),
      form(7, [section(9, 43), saved, section(11, 42), section(0, 42)]),
    ];

    expect(selected.sectionsFromChart(chart, patientFormId: 42), [saved]);
    expect(selected.sectionsFromChart(chart, patientFormId: 99), isEmpty);
    expect(selected.sectionsFromChart([], patientFormId: 42), isEmpty);
  });
}
