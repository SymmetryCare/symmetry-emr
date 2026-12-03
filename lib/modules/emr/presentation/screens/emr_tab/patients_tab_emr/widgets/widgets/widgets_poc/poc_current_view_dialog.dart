import 'package:flutter/material.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

/// "View Current POC" — the whole current Plan of Care on one scrolling
/// page (patient info, eligibility, diagnoses, medications … frequencies),
/// as in the ProHealth design.
///
/// TODO(backend): content is static sample text from the design; replace
/// [_samplePocDocument] with the patient's current POC once an API exists.
Future<void> showCurrentPocDialog(BuildContext context, {String patientName = ''}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final size = MediaQuery.sizeOf(ctx);
      return DialogueTemplateNoButtons(
        title: 'Plan of Care',
        width: size.width < 940 ? size.width - 24 : 900,
        height: size.height - 60,
        body: [
          for (final s in _samplePocDocument(patientName)) _PocDocSectionView(s),
        ],
      );
    },
  );
}

// ── Document model ────────────────────────────────────────────────────────────

enum _K { sub, line, bullet, field, note }

class _B {
  final _K kind;
  final String text;
  final String value; // only for [_K.field]
  const _B(this.kind, this.text, [this.value = '']);
}

_B _sub(String t) => _B(_K.sub, t);
_B _l(String t) => _B(_K.line, t);
_B _bul(String t) => _B(_K.bullet, t);
_B _f(String label, String value) => _B(_K.field, label, value);
_B _note(String t) => _B(_K.note, t);

class _PocDocSection {
  final String title;
  final List<_B> blocks;
  const _PocDocSection(this.title, this.blocks);
}

// ── Views ─────────────────────────────────────────────────────────────────────

class _PocDocSectionView extends StatelessWidget {
  const _PocDocSectionView(this.section);
  final _PocDocSection section;

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    final fields = <_B>[];

    void flushFields() {
      if (fields.isEmpty) return;
      children.add(Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Wrap(
          spacing: 14,
          runSpacing: 3,
          children: [
            for (final f in fields)
              Text.rich(TextSpan(children: [
                TextSpan(text: '${f.text}: ', style: emrT(11, FontWeight.w700)),
                TextSpan(text: f.value, style: emrT(11)),
              ])),
          ],
        ),
      ));
      fields.clear();
    }

    for (final b in section.blocks) {
      if (b.kind == _K.field) {
        fields.add(b);
        continue;
      }
      flushFields();
      switch (b.kind) {
        case _K.sub:
          children.add(Padding(
            padding: EdgeInsets.only(top: children.isEmpty ? 0 : 8, bottom: 3),
            child: Text(b.text, style: emrT(11, FontWeight.w700)),
          ));
        case _K.line:
          // An empty line only ends a run of fields (starts a new row).
          if (b.text.isEmpty) break;
          children.add(Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(b.text, style: emrT(11).copyWith(height: 1.45)),
          ));
        case _K.bullet:
          children.add(Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: emrT(11)),
                Expanded(child: Text(b.text, style: emrT(11).copyWith(height: 1.45))),
              ],
            ),
          ));
        case _K.note:
          children.add(Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(b.text, style: emrT(11).copyWith(fontStyle: FontStyle.italic)),
          ));
        case _K.field:
          break;
      }
    }
    flushFields();

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: SelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (section.title.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(section.title, style: emrT(12, FontWeight.w700, EmrC.brand)),
              ),
            ...children,
          ],
        ),
      ),
    );
  }
}

// ── Sample content (from the design) ─────────────────────────────────────────

const _eff = 'Start Effective Date: 04/12/2025';

List<_PocDocSection> _samplePocDocument(String patientName) {
  final parts = patientName.trim().split(RegExp(r'\s+'));
  final first = patientName.trim().isEmpty ? 'John' : parts.first;
  final last = parts.length > 1 ? parts.last : 'Smith';

  return [
    _PocDocSection('PATIENT INFORMATION', [
      _f('LAST NAME', last),
      _f('FIRST NAME', first),
      _f('MI', 'A'),
      _f('DOB', '04/03/1954'),
      _f('GENDER', 'Male'),
      _f('MEDICARE ID', '1EG4-TE5-MK72'),
      _f('PATIENT HI CLAIM NO', '1EG4-TE5-MK72'),
      _f('MRN', '12345'),
    ]),
    _PocDocSection('OTHER RELEVANT INFORMATION', [
      _f('SOC DATE', '04/12/2025'),
      _l(''),
      _f('CERTIFICATION PERIOD', '04/12/2025 – 06/10/2025'),
    ]),
    _PocDocSection('ELIGIBILITY:', [
      _sub('HOMEBOUND STATUS:'),
      _l('This patient is currently homebound due to weakness as determined by skilled assessment. The patient '
          'needs standby assistance of another person to leave their place of residence and requires the use of '
          'FWW for safety with mobility. The patient is a fall risk as determined by scoring a 4 on the MAHC-10 '
          'standardized assessment. Additionally, the patient has severe cognitive deficits 2/2 Alzheimer\'s '
          'Disease causing the patient to be homebound at this time. $_eff'),
      _sub('FACE TO FACE ENCOUNTER:'),
      _l('I certify/recertify that the above-stated patient is homebound and that upon completion of the FTF '
          'encounter, has a need/continued need for intermittent skilled nursing, physical therapy, and/or speech '
          'or occupational therapy services in their home for their current diagnosis as outlined in their initial '
          'plan of care. This patient is under my care, and I will periodically review and update the plan of care '
          'as required. I further certify that this patient had a face-to-face on 04/10/2025 that was related to the '
          'primary reason the patient requires home health services. $_eff'),
    ]),
    _PocDocSection('DIAGNOSES:', [
      _l('G30.9 Alzheimer\'s disease, unspecified, $_eff'),
      _l('F02.80 Dementia in other diseases classified elsewhere, unspecified severity, without behavioral '
          'disturbance, psychotic disturbance, mood disturbance, and anxiety, $_eff'),
      _l('I10 Essential (primary) hypertension, $_eff'),
      _l('N18.2 Chronic kidney disease, stage 2 (mild), $_eff'),
      _l('R26.9 Unspecified abnormalities of gait and mobility, $_eff'),
    ]),
    _PocDocSection('MEDICATIONS:', [
      _l('Lisinopril 10 mg tablet, Oral, 10 mg Daily, Hypertension, $_eff'),
      _l('Metformin 500 mg tablet, Oral, 500 mg Twice Daily with Food, Type 2 Diabetes, $_eff'),
      _l('Atorvastatin 20 mg tablet, Oral, 20 mg Daily at Bedtime, Hyperlipidemia, $_eff'),
      _l('Insulin Glargine (Lantus) 100 units/mL, Subcutaneous, 20 units Daily at Bedtime, Type 2 Diabetes, '
          'Rotate injection sites, check fasting blood glucose daily, report BG <70 mg/dL or >300 mg/dL, $_eff'),
      _l('Apixaban (Eliquis) 5 mg tablet, Oral, 5 mg Twice Daily, Atrial Fibrillation (stroke prevention), '
          'Report bruising, bleeding gums, black/tarry stools, avoid NSAIDs unless approved, $_eff'),
      _l('Hydrocodone/Acetaminophen 5 mg/325 mg tablet, Oral, 1 tablet Every 6 hours as needed, Moderate to severe '
          'knee pain, Pain ≥ 5/10, do not exceed 4,000 mg acetaminophen/day, $_eff'),
      _l('Acetaminophen 650 mg tablet, Oral, 650 mg Every 6 hours as needed, Mild pain, Osteoarthritis, Max dose – '
          '4,000 mg/day (all sources combined), $_eff'),
      _l('Vitamin D3 1,000 IU tablet, Oral, 1,000 IU Daily, Vitamin D Deficiency, $_eff'),
      _l('Calcium Carbonate 500 mg tablet, Oral, 500 mg Twice Daily, Bone health, $_eff'),
    ]),
    _PocDocSection('ALLERGIES:', [
      _l('Penicillin – Rash, $_eff'),
      _l('No Known Food or latex allergies, $_eff'),
    ]),
    _PocDocSection('ADVANCE DIRECTIVES:', [_l('Full Code, $_eff')]),
    _PocDocSection('SAFETY MEASURES:', [
      for (final s in const [
        '24 hr. supervision',
        '911 Protocol',
        'Diabetic precautions',
        'Emergency Plan Developed',
        'Equipment Safety',
        'Fall Precautions',
        'Keep Pathways Clear',
        'Medication Safety/Storage',
        'Safety in ADLs',
        'Slow Position Change',
        'Standard Precautions/Infection Control',
        'Support During Transfer and Ambulation',
        'Use of Assistive Devices',
      ])
        _l('$s, $_eff'),
    ]),
    _PocDocSection('DME/SUPPLIES', [
      _sub('DME:'),
      for (final s in const ['Grab bars', 'Shower Chair', 'Walker', 'Wheelchair']) _l('$s, $_eff'),
    ]),
    _PocDocSection('FUNCTIONAL LIMITATIONS:', [
      for (final s in const ['Fall Risk', 'Ambulation', 'Endurance', 'Dyspnea With Min. Exertion'])
        _l('$s, $_eff'),
    ]),
    _PocDocSection('ACTIVITIES PERMITTED:', [
      for (final s in const [
        'Exercises as prescribed',
        'No weightbearing limitations',
        'Use of Walker for Ambulation',
        'Use of Wheelchair for Mobility',
      ])
        _l('$s, $_eff'),
    ]),
    _PocDocSection('MENTAL STATUS:', [
      _l('Alert, $_eff'),
      _l('Oriented x person, $_eff'),
    ]),
    _PocDocSection('NUTRITIONAL REQUIREMENTS:', [
      _l('Cardiac Diet, $_eff'),
      _l('Diabetic Diet, $_eff'),
    ]),
    _PocDocSection('PROGNOSIS:', [_l('Fair, $_eff')]),
    _PocDocSection('REHAB POTENTIAL:', [
      _l('Good/Marked improvement in functional status is expected, $_eff'),
    ]),
    _PocDocSection('INTERVENTIONS/GOALS:', [
      _sub('VITAL SIGN PARAMETERS:'),
      _l('Notify Physician if:'),
      _l('– Systolic BP less than 95 or greater than 140 mmHg'),
      _l('– Diastolic BP less than 60 or greater than 90 mmHg'),
      _l('– Pulse less than 60 or greater than 100'),
      _l('– Temperature greater than 100 degrees F'),
      _l('– O2 Saturation less than 90%'),
      _l('– Check O2 Sat as needed for S/S of cardiopulmonary distress'),
      _l('– Pain Rating is greater than 6 on 0–10 scale'),
      _l('– Glucose (if diabetic) glucometer blood sugar less than 70 or greater than 250, $_eff'),
      _sub('PATIENT CENTERED GOAL:'),
      _l('Walk better, $_eff, Achieve By Date: 06/10/2025'),
      _sub('REHOSPITALIZATION/EMERGENCY ROOM VISIT RISK INTERVENTIONS:'),
      _l('Assess patient\'s knowledge, ability, resources, and adherence to medication regimen, $_eff'),
      _l('Establish a patient emergency plan and instruct for 24-hour contact, $_eff'),
      _sub('REHOSPITALIZATION/EMERGENCY ROOM VISIT RISK GOALS:'),
      _l('Patient/Caregiver will verbalize/demonstrate understanding of symptom management, resource utilization, '
          'and medication management to reduce unplanned hospital or emergency department visits, $_eff, '
          'Achieve By Date: 06/10/2025'),
      _sub('CARDIOVASCULAR INTERVENTIONS'),
      _l('Hypertension (HTN): Signs and symptoms of HTN shared with the patient or caregiver include nosebleeds, '
          'dizziness, weakness, headaches, tinnitus, blurred vision, and altered levels of consciousness, $_eff'),
      _sub('CARDIOVASCULAR GOALS'),
      _l('Patient/caregiver will verbalize/demonstrate an ability to manage HTN disease as evidenced by:'),
      _bul('Maintain BP reading within physician-established parameters.'),
      _bul('Verbalizing an understanding of complications related to HTN, such as SOB, headaches, chest pain, '
          'vision changes, and confusion.'),
      _bul('No unplanned hospitalizations. $_eff, Achieve By Date: 06/10/2025'),
    ]),
    _PocDocSection('DISCHARGE PLANNING:', [
      _l('Discharge to care of: Self/Caregiver/Physician, $_eff'),
    ]),
    _PocDocSection('FREQUENCY/DURATION:', [
      _l('RN/LVN: 1W4, 2W4 starting 04/10/2025'),
      _l('PT/PTA: 2W2 starting 04/13/2025'),
    ]),
    _PocDocSection('VERBAL START OF CARE:', [
      _l('04/12/2025'),
      _note('Date physician signed POC was received by the HHA: 04/10/2025'),
    ]),
  ];
}
