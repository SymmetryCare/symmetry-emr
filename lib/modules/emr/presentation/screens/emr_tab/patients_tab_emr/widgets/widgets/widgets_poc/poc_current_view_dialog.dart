import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/data/api/managers/emr_module_manager/emr_patient_manager/poc_manager.dart';
import 'package:symmetry_emr/modules/emr/data/models/emr_module_data/patient_tab_data/poc_data.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_const/emr_ris_style.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/patients_tab_emr/widgets/widgets/widgets_poc/poc_async.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/popup_const_emr.dart';

/// "View Current POC" — the whole current Plan of Care on one scrolling
/// page (patient info, eligibility, diagnoses, medications ... frequencies),
/// from GET /plan-of-care/patient/{id}/document.
Future<void> showCurrentPocDialog(
  BuildContext context, {
  required int ptId,
  String patientName = '',
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final size = MediaQuery.sizeOf(ctx);
      return DialogueTemplateNoButtons(
        title: 'Plan of Care',
        width: size.width < 940 ? size.width - 24 : 900,
        height: size.height - 60,
        body: [_PocDocBody(ptId: ptId)],
      );
    },
  );
}

class _PocDocBody extends StatelessWidget {
  final int ptId;
  const _PocDocBody({required this.ptId});

  @override
  Widget build(BuildContext context) {
    return PocLoader<PocDocument>(
      load: (c) => getPocDocument(c, ptId),
      builder: (context, doc, ctl) {
        final sections = _toSections(doc);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [for (final s in sections) _PocDocSectionView(s)],
        );
      },
    );
  }
}

// ── Document model ────────────────────────────────────────────────────────────

enum _K { sub, line, bullet, field, note }

class _B {
  final _K kind;
  final String text;
  final String value; // only for [_K.field]
  const _B(this.kind, this.text, [this.value = '']);
}

_B _l(String t) => _B(_K.line, t);
_B _f(String label, String value) => _B(_K.field, label, value);
_B _note(String t) => _B(_K.note, t);

_K _kindOf(String k) => switch (k) {
      'sub' => _K.sub,
      'bullet' => _K.bullet,
      'field' => _K.field,
      'note' => _K.note,
      _ => _K.line,
    };

class _PocDocSection {
  final String title;
  final List<_B> blocks;
  const _PocDocSection(this.title, this.blocks);
}

List<_PocDocSection> _toSections(PocDocument d) {
  return [
    _PocDocSection('PATIENT INFORMATION', [
      _f('LAST NAME', d.lastName),
      _f('FIRST NAME', d.firstName),
      _f('DOB', pocDate(d.dob)),
      _f('GENDER', d.gender),
      _f('MEDICARE ID', d.medicareId),
      _f('PATIENT HI CLAIM NO', d.hiClaimNo),
      _f('MRN', d.mrn),
    ]),
    _PocDocSection('CERTIFICATION PERIOD', [
      _l('${pocDate(d.certFrom)} - ${pocDate(d.certTo)}'),
    ]),
    for (final s in d.sections)
      if (s.blocks.isNotEmpty)
        _PocDocSection(s.title, [
          for (final b in s.blocks) _B(_kindOf(b.kind), b.text, b.value),
        ]),
    if (d.signedReceivedDate.isNotEmpty)
      _PocDocSection('', [
        _note('Date physician signed POC was received by the HHA: ${pocDate(d.signedReceivedDate)}'),
      ]),
  ];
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
                TextSpan(text: '${f.text}: ', style: emrT(FontSize.s12, FontWeight.w700)),
                TextSpan(text: f.value, style: emrT(FontSize.s12)),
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
            child: Text(b.text, style: emrT(FontSize.s12, FontWeight.w700)),
          ));
        case _K.line:
          // An empty line only ends a run of fields (starts a new row).
          if (b.text.isEmpty) break;
          children.add(Padding(
            padding: const EdgeInsets.only(bottom: 3),
            child: Text(b.text, style: emrT(FontSize.s12).copyWith(height: 1.45)),
          ));
        case _K.bullet:
          children.add(Padding(
            padding: const EdgeInsets.only(left: 12, bottom: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('•  ', style: emrT(FontSize.s12)),
                Expanded(child: Text(b.text, style: emrT(FontSize.s12).copyWith(height: 1.45))),
              ],
            ),
          ));
        case _K.note:
          children.add(Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(b.text, style: emrT(FontSize.s12).copyWith(fontStyle: FontStyle.italic)),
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
                child: Text(section.title, style: emrT(FontSize.s13, FontWeight.w700, EmrC.brand)),
              ),
            ...children,
          ],
        ),
      ),
    );
  }
}
