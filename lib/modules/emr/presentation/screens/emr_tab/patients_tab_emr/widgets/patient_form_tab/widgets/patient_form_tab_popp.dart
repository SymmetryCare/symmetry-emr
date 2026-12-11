import 'package:flutter/material.dart';
import 'package:symmetry_emr/app/resources/value_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/dialogue_template.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/hr/manage/widgets/custom_icon_button_constant.dart';

import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/em/widgets/button_constant.dart';

/// Patient details shown at the top of the "Confirm Details" popup.
class PatientFormConfirmInfo {
  final String name;
  final String initials;
  final Color avatarColor;
  final String dob;        // already formatted, e.g. 05/08/2001 | 25y
  final String diagnosis;
  final String mrn;
  final String address;

  const PatientFormConfirmInfo({
    required this.name,
    required this.initials,
    required this.avatarColor,
    required this.dob,
    required this.diagnosis,
    required this.mrn,
    required this.address,
  });
}

/// Whether a patient form is completed, from its backend status and sections.
class PatientFormCompletion {
  final bool isCompleted;
  final int filledSections;
  final int totalSections;

  const PatientFormCompletion({
    required this.isCompleted,
    required this.filledSections,
    required this.totalSections,
  });

  static const _completedStatuses = {
    'SUBMITTED_BY_CLINICIAN',
    'QA_APPROVED',
    'ASSIGNED_TO_CODER',
    'COMPLETED',
    'SUBMITTED',
  };

  /// [status] is PatientForm.fillStatus; [sectionFilled] is each section's
  /// fill flag. A form counts as completed when its status says submitted /
  /// approved, or — if the status is unknown — when every section is filled.
  factory PatientFormCompletion.from(String status, List<bool> sectionFilled) {
    final filled = sectionFilled.where((f) => f).length;
    final total = sectionFilled.length;
    final s = status.trim().toUpperCase();
    final bool completed;
    if (_completedStatuses.contains(s)) {
      completed = true;
    } else if (s.isEmpty || s == 'UNKNOWN') {
      completed = total > 0 && filled == total;
    } else {
      completed = false;
    }
    return PatientFormCompletion(
        isCompleted: completed, filledSections: filled, totalSections: total);
  }
}

/// Small Completed / In Progress tag shown in the Confirm Details popup.
class PatientFormStatusTag extends StatelessWidget {
  final PatientFormCompletion completion;
  const PatientFormStatusTag({super.key, required this.completion});

  @override
  Widget build(BuildContext context) {
    final done = completion.isCompleted;
    final color = done ? const Color(0xFF2E9E5B) : const Color(0xFFE0891B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        done ? 'Completed' : 'In Progress',
        style: TextStyle(
            fontSize: FontSize.s10, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}

/// "Confirm Details" popup shown before a patient form is opened.
/// Returns `true` from the dialog when the user taps Yes.
class PatientFormTabPopp extends StatefulWidget {
  final String formTitle;
  final PatientFormConfirmInfo patient;

  /// A saved form's progress, shown as Status. Null for a new form (Patient
  /// Forms tab), which has no status yet.
  final PatientFormCompletion? completion;

  const PatientFormTabPopp({
    super.key,
    required this.formTitle,
    required this.patient,
    this.completion,
  });

  @override
  State<PatientFormTabPopp> createState() => _PatientFormTabPoppState();
}

class _PatientFormTabPoppState extends State<PatientFormTabPopp> {
  DateTime _selectedDate = DateTime.now();

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  String get _formattedDate =>
      '${_selectedDate.month.toString().padLeft(2, '0')}/'
      '${_selectedDate.day.toString().padLeft(2, '0')}/'
      '${_selectedDate.year}';

  TextStyle get _label => TextStyle(
      fontSize: FontSize.s11,
      fontWeight: FontWeight.w600,
      color: ColorManager.darkgrey);

  TextStyle get _value =>
      TextStyle(fontSize: FontSize.s11, color: ColorManager.grey);

  @override
  Widget build(BuildContext context) {
    final p = widget.patient;
    final c = widget.completion;
    return DialogueTemplate(
      width: AppSize.s400,
      height: 480,
      isScrollable: true,
      title: "Confirm Details",
      body: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppPadding.p10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Patient Details',
                  style: TextStyle(
                      fontSize: FontSize.s13,
                      fontWeight: FontWeight.w600,
                      color: ColorManager.darkgrey)),
              const SizedBox(height: AppSize.s20),

              // Avatar + patient info
              Row(
                children: [
                  CircleAvatar(
                    radius: AppSize.s20,
                    backgroundColor: p.avatarColor,
                    child: Text(p.initials,
                        style: const TextStyle(
                            fontSize: FontSize.s13,
                            fontWeight: FontWeight.w700,
                            color: Colors.white)),
                  ),
                  const SizedBox(width: AppSize.s10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: FontSize.s13,
                                fontWeight: FontWeight.w600,
                                color: ColorManager.darkgrey)),
                        Text(p.dob,
                            style: TextStyle(
                                fontSize: FontSize.s12,
                                color: ColorManager.grey)),
                        Text(p.diagnosis,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: FontSize.s12,
                                color: ColorManager.grey)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSize.s16),

              // MRN + Address
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('MRN:', style: _label),
                        Text(p.mrn, style: _value),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.location_on_outlined,
                            size: AppSize.s14, color: ColorManager.blueprime),
                        const SizedBox(width: AppSize.s4),
                        Flexible(
                          child: Text(p.address,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: _value),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSize.s16),

              // Form type + status, date picker
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Form Type:', style: _label),
                        Text(widget.formTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: _value),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSize.s10),
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(AppSize.s6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppPadding.p10, vertical: AppPadding.p8),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFCCCCCC)),
                        borderRadius: BorderRadius.circular(AppSize.s6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_formattedDate,
                              style: TextStyle(
                                  fontSize: FontSize.s12,
                                  color: ColorManager.darkgrey)),
                          const SizedBox(width: AppSize.s8),
                          Icon(Icons.calendar_month_outlined,
                              size: AppSize.s16, color: ColorManager.blueprime),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSize.s12),

              // Completion status (a saved form only)
              if (c != null) ...[
              Row(
                children: [
                  Text('Status:', style: _label),
                  const SizedBox(width: AppSize.s8),
                  PatientFormStatusTag(completion: c),
                  if (c.totalSections > 0) ...[
                    const SizedBox(width: AppSize.s8),
                    Flexible(
                      child: Text(
                          '${c.filledSections} of ${c.totalSections} sections filled',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _value),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSize.s20),
              ] else
                const SizedBox(height: AppSize.s8),

              Center(
                child: Text(
                    c == null
                        ? 'Do you want to start this form?'
                        : 'Do you really want to open this form?',
                    style: TextStyle(
                        fontSize: FontSize.s13,
                        fontWeight: FontWeight.w500,
                        color: ColorManager.darkgrey)),
              ),
            ],
          ),
        ),
      ],
      bottomButtons: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomButtonTransparent(
              text: "Cancel",
              onPressed: () => Navigator.of(context).pop(false)),
          const SizedBox(width: AppSize.s12),
          CustomElevatedButton(
            width: AppSize.s105,
            height: AppSize.s30,
            text: "Yes",
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
  }
}

class PatientFormTabPopupIncidentReport extends StatefulWidget {
  const PatientFormTabPopupIncidentReport({super.key});

  @override
  State<PatientFormTabPopupIncidentReport> createState() =>
      _PatientFormTabPopupIncidentReportState();
}

class _PatientFormTabPopupIncidentReportState
    extends State<PatientFormTabPopupIncidentReport> {
  String? _selectedForm;
  DateTime? _selectedDate;

  static const List<String> _formOptions = [
    'Incident Report',
    'Care Coordination Note',
    'Physician Order',
    'Supervisory Visit',
    'Infection Control Report',
  ];

  Future<void> _pickDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  String get _formattedDate {
    if (_selectedDate == null) return '08/05/2025';
    return '${_selectedDate!.month.toString().padLeft(2, '0')}/'
        '${_selectedDate!.day.toString().padLeft(2, '0')}/'
        '${_selectedDate!.year}';
  }

  @override
  Widget build(BuildContext context) {
    return DialogueTemplate(
      width: AppSize.s400,
      height: AppSize.s420,
      title: "Confirm Details",
      body: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppPadding.p10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Patient Details label
              Text(
                'Patient Details',
                style: TextStyle(
                  fontSize: FontSize.s13,
                  fontWeight: FontWeight.w600,
                  color: ColorManager.darkgrey,
                ),
              ),
              const SizedBox(height: AppSize.s20),

              // Avatar + patient info
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const CircleAvatar(
                    radius: AppSize.s20,
                    backgroundColor: Color(0xFFE0C99A),
                    child: Text(
                      'JS',
                      style: TextStyle(
                        fontSize: FontSize.s13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSize.s10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'John Scott',
                        style: TextStyle(
                          fontSize: FontSize.s13,
                          fontWeight: FontWeight.w600,
                          color: ColorManager.darkgrey,
                        ),
                      ),
                      Text(
                        '05/08/2001 | 25y',
                        style: TextStyle(fontSize: FontSize.s12, color: ColorManager.grey),
                      ),
                      Text(
                        'Anxiety',
                        style: TextStyle(fontSize: FontSize.s12, color: ColorManager.grey),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: AppSize.s16),
              // MRN + Address row
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'MRN:',
                          style: TextStyle(
                            fontSize: FontSize.s11,
                            fontWeight: FontWeight.w600,
                            color: ColorManager.darkgrey,
                          ),
                        ),
                        Text(
                          'TFGH#23984512',
                          style: TextStyle(fontSize: FontSize.s11, color: ColorManager.grey),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.location_on_outlined,
                            size: AppSize.s14, color: ColorManager.blueprime),
                        const SizedBox(width: AppSize.s4),
                        Flexible(
                          child: Text(
                            '132 My Street, Kingston,\nNew York 12401',
                            style: TextStyle(fontSize: FontSize.s11, color: ColorManager.grey),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSize.s16),

              // Select Form dropdown + Date picker row
              Row(mainAxisAlignment: MainAxisAlignment.start,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Select Form dropdown
                  Expanded(
                    child: Container(
                      height: AppSize.s36,
                      padding: const EdgeInsets.symmetric(horizontal: AppPadding.p10),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFCCCCCC)),
                        borderRadius: BorderRadius.circular(AppSize.s6),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedForm,
                          hint: Text(
                            'Select Form',
                            style: TextStyle(
                              fontSize: FontSize.s12,
                              color: ColorManager.grey,
                            ),
                          ),
                          icon: Icon(Icons.keyboard_arrow_down,
                              size: AppSize.s18, color: ColorManager.grey),
                          isExpanded: true,
                          items: _formOptions
                              .map((form) => DropdownMenuItem(
                            value: form,
                            child: Text(
                              form,
                              style: TextStyle(
                                fontSize: FontSize.s12,
                                color: ColorManager.darkgrey,
                              ),
                            ),
                          ))
                              .toList(),
                          onChanged: (val) => setState(() => _selectedForm = val),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: AppSize.s60),

                  // Date picker
                  Expanded(
                    child: GestureDetector(
                      onTap: _pickDate,
                      child: Container(
                        height: AppSize.s36,
                        padding: const EdgeInsets.symmetric(horizontal: AppPadding.p10),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFCCCCCC)),
                          borderRadius: BorderRadius.circular(AppSize.s6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _formattedDate,
                              style: TextStyle(
                                fontSize: FontSize.s12,
                                color: ColorManager.darkgrey,
                              ),
                            ),
                            const SizedBox(width: AppSize.s8),
                            Icon(Icons.calendar_month_outlined,
                                size: AppSize.s16, color: ColorManager.blueprime),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 60,)
                ],
              ),

              const SizedBox(height: AppSize.s20),

              // Confirmation question
              Center(
                child: Text(
                  'Do you really want to open this form?',
                  style: TextStyle(
                    fontSize: FontSize.s13,
                    fontWeight: FontWeight.w500,
                    color: ColorManager.darkgrey,
                  ),
                ),
              ),
            ],
          ),
        )

      ],
      bottomButtons: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CustomButtonTransparent(text: "Cancel", onPressed: () => Navigator.pop(context)),
          const SizedBox(width: AppSize.s12),
          CustomElevatedButton(
            width: AppSize.s105,
            height: AppSize.s30,
            text: "Yes",
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}