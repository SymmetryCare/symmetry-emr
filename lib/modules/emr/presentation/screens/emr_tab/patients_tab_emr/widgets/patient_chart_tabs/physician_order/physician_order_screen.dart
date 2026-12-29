import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:symmetry_emr/app/resources/color.dart';
import 'package:symmetry_emr/app/resources/font_manager.dart';
import 'package:symmetry_emr/app/services/time/us_date.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/physician_order_required.dart';
import 'package:symmetry_emr/modules/emr/presentation/screens/emr_tab/emr_dashbord/emr_top_menu.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/app_bar/app_bar.dart';
import 'package:symmetry_emr/modules/emr/providers/hh_emr/visit_details_provider.dart';
import 'package:symmetry_emr/presentation/shared/widgets/status_popup.dart';

/// Opens the Home Health Physician Orders screen for the patient whose chart
/// is open. Used by the medication name in Discontinued Medications and the
/// highlighted parts of Drug Interactions.
Future<void> openPhysicianOrderForm(BuildContext context) {
  EMRSelectedPatient? selected;
  try {
    selected = context.read<EMRNavigationController>().selectedPatient;
  } catch (_) {}
  return Navigator.of(context).push(MaterialPageRoute<void>(
    builder: (_) => PhysicianOrderScreen(patient: selected),
  ));
}

// Colours from the ProHealth "Home Health Physician Orders" design.
const _kLabel = Color(0xFF575757);
const _kValue = Color(0xFF575757);
const _kHint = Color(0xFFB1B1B1);
const _kBorder = Color(0xFFB9B9B9);
const _kBorderLight = Color(0xFFDADADA);
const _kReadOnlyText = Color(0xFFA7A7A7);

TextStyle _label() => const TextStyle(
    fontSize: FontSize.s10, fontWeight: FontWeight.w600, color: _kLabel);
TextStyle _value() =>
    const TextStyle(fontSize: FontSize.s10, color: _kValue);

/// Physicians to pick from. TODO(backend): load the agency's physicians and
/// their details; these are samples (the first is the patient's physician
/// from the chart when there is one).
class _Physician {
  final String name, address, city, state, zip, npi, phone, fax;
  const _Physician(this.name, this.address, this.city, this.state, this.zip,
      this.npi, this.phone, this.fax);
}

const _kSamplePhysicians = [
  _Physician('Dr. Michael Chen', '2125 Oak Grove Rd', 'Walnut Creek', 'CA',
      '94598-2536', '1467583920', '925-555-0142', '925-555-0143'),
  _Physician('Dr. Sarah Patel', '1450 Treat Blvd', 'Walnut Creek', 'CA',
      '94597-7102', '1295847361', '925-555-0175', '925-555-0176'),
  _Physician('Dr. James Rivera', '2700 Grant St', 'Concord', 'CA',
      '94520-2265', '1730492856', '925-555-0118', '925-555-0119'),
];

/// TODO(backend): the patient's episodes and the order types.
const _kPlansOfCare = [
  'Current episode Plan of Care',
  'Previous episode Plan of Care',
];
const _kOrderTypes = [
  'Discontinue Medication',
  'New Medication',
  'Change Medication',
  'Change Visit Frequency',
  'Wound Care',
  'Lab Order',
  'Other',
];

enum _OrderKind { verbal, nonVerbal }

/// Home Health Physician Orders, rebuilt from the ProHealth screenshot.
///
/// TODO(backend): no physician order API yet. Patient name, MRN and the
/// patient's physician come from the open chart; DOB and location details
/// aren't in the chart data, so they are typed in. Nothing is saved.
class PhysicianOrderScreen extends StatefulWidget {
  final EMRSelectedPatient? patient;
  const PhysicianOrderScreen({super.key, this.patient});

  @override
  State<PhysicianOrderScreen> createState() => _PhysicianOrderScreenState();
}

class _PhysicianOrderScreenState extends State<PhysicianOrderScreen> {
  final _last = TextEditingController();
  final _first = TextEditingController();
  final _mrn = TextEditingController();
  final _locationName = TextEditingController();
  final _locationAddress = TextEditingController();
  final _locationCity = TextEditingController();
  final _locationState = TextEditingController();
  final _locationZip = TextEditingController();
  final _locationFax = TextEditingController();
  final _locationPhone = TextEditingController();
  final _communication = TextEditingController();
  final _receivedBy = TextEditingController();
  final _receivedFrom = TextEditingController();
  final _frequency = {
    for (final d in ['SN', 'PT', 'MSW', 'RD', 'OT', 'ST', 'HHA', 'Other'])
      d: TextEditingController(),
  };

  late final List<_Physician> _physicians;
  _Physician? _physician;
  DateTime? _dob;
  _OrderKind? _kind;
  DateTime? _dateReceived;
  TimeOfDay? _timeReceived;
  DateTime? _effectiveDate;
  bool _readBack = false;
  String? _planOfCare;
  String? _order;
  String? _signatureFile;

  /// Set after a Submit with missing details: the fields to outline in red.
  Set<String> _missing = {};

  @override
  void initState() {
    super.initState();
    final p = widget.patient;
    final name = (p?.name ?? '').trim();
    if (name.contains(',')) {
      final i = name.indexOf(',');
      _last.text = name.substring(0, i).trim();
      _first.text = name.substring(i + 1).trim();
    } else if (name.contains(' ')) {
      final i = name.lastIndexOf(' ');
      _first.text = name.substring(0, i).trim();
      _last.text = name.substring(i + 1).trim();
    } else {
      _first.text = name;
    }
    final mrn = (p?.mrn ?? '').trim();
    if (mrn.isNotEmpty && mrn != '0') _mrn.text = mrn;
    final chartPhysician = (p?.physician ?? '').trim();
    _physicians = [
      if (chartPhysician.isNotEmpty &&
          !_kSamplePhysicians.any((e) => e.name == chartPhysician))
        _Physician(chartPhysician, '', '', '', '', '', '', ''),
      ..._kSamplePhysicians,
    ];
  }

  @override
  void dispose() {
    for (final c in [
      _last, _first, _mrn, _locationName, _locationAddress, _locationCity,
      _locationState, _locationZip, _locationFax, _locationPhone,
      _communication, _receivedBy, _receivedFrom, ..._frequency.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Set<String> _findMissing() => {
        if (_physician == null) 'physician',
        if (_kind == null) 'kind',
        if (_kind == _OrderKind.verbal) ...{
          if (_receivedBy.text.trim().isEmpty) 'receivedBy',
          if (_receivedFrom.text.trim().isEmpty) 'receivedFrom',
          if (_dateReceived == null) 'dateReceived',
          if (_timeReceived == null) 'timeReceived',
          if (!_readBack) 'readBack',
        },
        if (_effectiveDate == null) 'effectiveDate',
        if (_order == null) 'order',
      };

  // TODO(backend): save the order as a draft.
  void _saveAndClose() => Navigator.of(context).pop();

  /// Submit and Next both check the form first. TODO(backend): send it.
  Future<void> _submit() async {
    final missing = _findMissing();
    setState(() => _missing = missing);
    if (missing.isNotEmpty) {
      await showDialog<void>(
        context: context,
        builder: (_) => StatusPopup.warning(
          missing.contains('kind')
              ? physicianOrderChoiceRequiredMessage
              : 'Please fill in the fields outlined in red.',
          title: 'Some details are missing',
        ),
      );
      return;
    }
    final navigator = Navigator.of(context);
    await showDialog<void>(
      context: context,
      builder: (_) =>
          const StatusPopup.success('Physician Order Submitted Successfully'),
    );
    if (mounted) navigator.pop();
  }

  Future<void> _pickDate(DateTime? current, ValueChanged<DateTime> onPicked,
      {bool past = false}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(1900),
      lastDate: past ? now : DateTime(now.year + 5),
    );
    if (picked != null) setState(() => onPicked(picked));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _timeReceived ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _timeReceived = picked);
  }

  Future<void> _pickSignature() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg', 'pdf'],
      withData: true,
    );
    final file = result?.files.firstOrNull;
    if (file != null) setState(() => _signatureFile = file.name);
  }

  String _time(TimeOfDay t) =>
      DateFormat('hh:mm a').format(DateTime(2000, 1, 1, t.hour, t.minute));

  // ── Layout ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: PreferredSize(
        preferredSize: const Size(double.maxFinite, 100),
        child: ApplicationEmrAppBar(
          headingText: 'EMR- Clinician',
          body: const [
            // The clinician desktop's top menu, as on the OASIS forms.
            Expanded(child: EmrFormTopMenu()),
            SizedBox(width: 16),
          ],
        ),
      ),
      body: LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 900;
        final side = wide ? 56.0 : 16.0;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(side, 20, side, 40),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1160),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(),
                  const SizedBox(height: 28),
                  _card(_patientAndPhysician(wide)),
                  const SizedBox(height: 24),
                  _orderKind(),
                  const SizedBox(height: 24),
                  _card(_verbalOrder(wide)),
                  const SizedBox(height: 22),
                  _card(_labelled('Plan of Care', _select(
                    key: 'planOfCare',
                    value: _planOfCare,
                    items: _kPlansOfCare,
                    width: 300,
                    onChanged: (v) => setState(() => _planOfCare = v),
                  ), width: 74)),
                  const SizedBox(height: 22),
                  _card(_visitFrequency(wide)),
                  const SizedBox(height: 22),
                  _card(_labelled('Orders:', _select(
                    key: 'order',
                    value: _order,
                    items: _kOrderTypes,
                    width: 300,
                    onChanged: (v) => setState(() => _order = v),
                  ), width: 54)),
                  const SizedBox(height: 22),
                  _card(_signature()),
                  const SizedBox(height: 90),
                  _buttons(),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _header() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back, size: 20, color: _kLabel),
            ),
            const SizedBox(width: 4),
            const Text('Physician Order',
                style: TextStyle(
                    fontSize: FontSize.s14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4B4B4B))),
          ]),
          const Text('HOME HEALTH PHYSICIAN ORDERS',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: FontSize.s13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4B4B4B))),
        ],
      );

  /// White section with the design's soft shadow under it.
  Widget _card(Widget child) => Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [
            BoxShadow(
                color: Color(0x29000000), blurRadius: 4, offset: Offset(0, 2)),
          ],
        ),
        child: child,
      );

  Widget _columns(bool wide, Widget left, Widget right) => wide
      ? Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: left),
            const SizedBox(width: 40),
            Expanded(child: right),
          ],
        )
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [left, const SizedBox(height: 14), right],
        );

  Widget _patientAndPhysician(bool wide) {
    final p = _physician;
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Patient Name:', style: _label()),
        const SizedBox(height: 12),
        _labelled('Last:', Row(children: [
          _field(_last, width: 85),
          const SizedBox(width: 22),
          Text('First:', style: _label().copyWith(fontWeight: FontWeight.w400)),
          const SizedBox(width: 10),
          _field(_first, width: 85),
        ]), plain: true),
        _labelled('Location Name:', _field(_locationName, width: 226)),
        _labelled('Location Address:', _field(_locationAddress, width: 226)),
        _labelled('City:', Row(children: [
          _field(_locationCity, width: 85),
          const SizedBox(width: 10),
          Text('State', style: _label().copyWith(fontWeight: FontWeight.w400)),
          const SizedBox(width: 22),
          _field(_locationState, width: 85),
        ]), plain: true, right: true),
        _labelled('Zip', _field(_locationZip, width: 85),
            plain: true, right: true),
        _labelled('Location Fax:', _field(_locationFax, width: 226)),
        _labelled('Location Phone:', _field(_locationPhone, width: 226)),
      ],
    );
    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _labelled('MR Number:', _field(_mrn, width: 104), width: 100),
        _labelled('DOB:', _dateBox(_dob, width: 104,
            onTap: () => _pickDate(_dob, (d) => _dob = d, past: true)),
            width: 100),
        _labelled('Physician Name:', _select(
          key: 'physician',
          value: p?.name,
          items: [for (final e in _physicians) e.name],
          width: 226,
          onChanged: (v) => setState(() =>
              _physician = _physicians.firstWhere((e) => e.name == v)),
        ), width: 100),
        _labelled('physician Address:',
            _readOnly(p?.address, '2125 Oak Grove Rd', width: 226),
            width: 100),
        _labelled('City:', Row(children: [
          _readOnly(p?.city, 'Walnut Creek', width: 85),
          const SizedBox(width: 12),
          Text('State:', style: _label().copyWith(fontWeight: FontWeight.w400)),
          const SizedBox(width: 16),
          _readOnly(p?.state, 'CA', width: 85),
        ]), plain: true, right: true, width: 100),
        _labelled('Zip:', _readOnly(p?.zip, '94598-2536', width: 85),
            plain: true, right: true, width: 100),
        _labelled('Physician NPI:', _readOnly(p?.npi, '', width: 226),
            width: 100),
        _labelled('Physician Phone:',
            _readOnly(p?.phone, 'Enter text', width: 226), width: 100),
        _labelled('Fax:', _readOnly(p?.fax, '', width: 226), width: 100),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _columns(wide, left, right),
        const SizedBox(height: 6),
        Text('Physician Communication:', style: _label()),
        const SizedBox(height: 18),
        FractionallySizedBox(
          widthFactor: wide ? 0.78 : 1,
          child: _field(_communication, height: 42, maxLines: 3, center: false),
        ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _orderKind() {
    Widget radio(_OrderKind kind, String text) => InkWell(
          onTap: () => setState(() => _kind = kind),
          borderRadius: BorderRadius.circular(4),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(
                _kind == kind
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 16,
                color: _kind == kind
                    ? ColorManager.blueprime
                    : (_missing.contains('kind') ? ColorManager.red : _kLabel),
              ),
              const SizedBox(width: 6),
              Text(text, style: _label()),
            ]),
          ),
        );
    return Center(
      child: Wrap(spacing: 64, runSpacing: 8, children: [
        radio(_OrderKind.verbal, 'Verbal Order'),
        radio(_OrderKind.nonVerbal, 'Non-Verbal Order'),
      ]),
    );
  }

  Widget _verbalOrder(bool wide) {
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _labelled('Verbal Order received by:',
            _field(_receivedBy, width: 226, hint: 'Enter text', key: 'receivedBy'),
            width: 140),
        _labelled('Date order received:', _dateBox(_dateReceived,
            width: 104, key: 'dateReceived',
            onTap: () => _pickDate(_dateReceived, (d) => _dateReceived = d)),
            width: 140),
        InkWell(
          onTap: () => setState(() => _readBack = !_readBack),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(
              _readBack ? Icons.check_box : Icons.check_box_outline_blank,
              size: 16,
              color: _missing.contains('readBack') && !_readBack
                  ? ColorManager.red
                  : ColorManager.blueprime,
            ),
            const SizedBox(width: 12),
            Text('Verbal Order read back and verified', style: _label()),
          ]),
        ),
      ],
    );
    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _labelled('Verbal Order received from:', _field(_receivedFrom,
            width: 226, hint: 'Enter text', key: 'receivedFrom'), width: 140),
        _labelled('Time order received:', _pickerBox(
          text: _timeReceived == null ? null : _time(_timeReceived!),
          hint: '00:00 AM',
          icon: Icons.timer_outlined,
          width: 104,
          key: 'timeReceived',
          onTap: _pickTime,
        ), width: 140),
        _labelled('Effective Date:', _dateBox(_effectiveDate,
            width: 104, key: 'effectiveDate',
            onTap: () => _pickDate(_effectiveDate, (d) => _effectiveDate = d)),
            width: 140),
      ],
    );
    return _columns(wide, left, right);
  }

  Widget _visitFrequency(bool wide) {
    Widget rows(List<String> ds) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final d in ds)
              _labelled('$d:', _field(_frequency[d]!, width: 226,
                  hint: 'Enter text'), width: 40),
          ],
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Visit Frequency', style: _label()),
        const SizedBox(height: 4),
        _columns(wide, rows(['SN', 'PT', 'MSW', 'RD']),
            rows(['OT', 'ST', 'HHA', 'Other'])),
      ],
    );
  }

  Widget _signature() => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Physician's Signature", style: _label()),
          const SizedBox(height: 14),
          Wrap(
            spacing: 26,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Material(
                color: ColorManager.blueprime,
                borderRadius: BorderRadius.circular(12),
                elevation: 2,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _pickSignature,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.file_upload_outlined,
                          size: 18, color: Colors.white),
                      SizedBox(width: 8),
                      Text('Upload Signature',
                          style: TextStyle(
                              fontSize: FontSize.s10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ]),
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _kBorder),
                ),
                child: Text(_signatureFile ?? 'No file chosen',
                    style: TextStyle(
                        fontSize: FontSize.s11,
                        color: _signatureFile == null ? _kHint : _kValue)),
              ),
            ],
          ),
        ],
      );

  Widget _buttons() {
    Widget white(String text, VoidCallback onTap) => _PillButton(
          text: text,
          onTap: onTap,
          background: Colors.white,
          foreground: const Color(0xFF4B4B4B),
        );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        white('Save and Close', _saveAndClose),
        white('Submit', _submit),
        _PillButton(
          text: 'Next',
          onTap: _submit,
          background: ColorManager.blueprime,
          foreground: Colors.white,
        ),
      ],
    );
  }

  // ── Small pieces ───────────────────────────────────────────────────────────

  /// "Label    field" on one line. [plain] labels are regular weight, and
  /// [right] ones sit at the right of the label column (City, Zip).
  Widget _labelled(String label, Widget child,
      {double width = 100, bool plain = false, bool right = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: width,
            child: Text(
              label,
              textAlign: right ? TextAlign.right : TextAlign.left,
              style: plain
                  ? _label().copyWith(fontWeight: FontWeight.w400)
                  : _label(),
            ),
          ),
          SizedBox(width: right ? 16 : 0),
          Flexible(child: child),
        ],
      ),
    );
  }

  Border _border(String? key, {bool light = false}) => Border.all(
        color: key != null && _missing.contains(key)
            ? ColorManager.red
            : (light ? _kBorderLight : _kBorder),
      );

  Widget _field(TextEditingController c,
      {double? width,
      double height = 22,
      String? hint,
      int maxLines = 1,
      bool center = true,
      String? key}) {
    // Typed-in boxes with an "Enter text" hint start at the left, as in
    // the design; prefilled value boxes are centred.
    if (hint != null) center = false;
    final multiLine = maxLines > 1;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: _border(key),
      ),
      alignment: multiLine ? Alignment.topLeft : Alignment.centerLeft,
      child: TextField(
        controller: c,
        maxLines: maxLines,
        textAlign: center ? TextAlign.center : TextAlign.start,
        style: _value(),
        cursorHeight: 12,
        onChanged: (_) {
          if (key != null && _missing.contains(key)) {
            setState(() => _missing = _findMissing().intersection(_missing));
          }
        },
        decoration: InputDecoration(
          isDense: true,
          border: InputBorder.none,
          hintText: hint ?? (center ? null : 'Enter text'),
          hintStyle: const TextStyle(fontSize: FontSize.s10, color: _kHint),
          contentPadding: multiLine
              ? const EdgeInsets.fromLTRB(22, 13, 22, 8)
              : EdgeInsets.symmetric(horizontal: center ? 8 : 22, vertical: 4),
        ),
      ),
    );
  }

  /// Filled in from the chosen physician; the hint is the design's sample.
  Widget _readOnly(String? value, String hint, {required double width}) {
    final has = value != null && value.isNotEmpty;
    final small = width < 120;
    return Container(
      width: width,
      height: 22,
      alignment: small ? Alignment.center : Alignment.centerLeft,
      padding: EdgeInsets.symmetric(horizontal: small ? 4 : 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: _border(null, light: true),
      ),
      child: Text(
        has ? value : hint,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
            fontSize: FontSize.s10, color: has ? _kValue : _kReadOnlyText),
      ),
    );
  }

  Widget _dateBox(DateTime? date,
          {required double width, required VoidCallback onTap, String? key}) =>
      _pickerBox(
        text: date == null ? null : usDate(date),
        hint: 'mm/dd/yyyy',
        icon: Icons.calendar_month_outlined,
        width: width,
        onTap: onTap,
        key: key,
      );

  Widget _pickerBox({
    required String? text,
    required String hint,
    required IconData icon,
    required double width,
    required VoidCallback onTap,
    String? key,
  }) {
    return InkWell(
      onTap: () {
        if (key != null) _missing.remove(key);
        onTap();
      },
      borderRadius: BorderRadius.circular(4),
      child: Container(
        width: width,
        height: 22,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: _border(key),
        ),
        child: Row(children: [
          Expanded(
            child: Text(text ?? hint,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: FontSize.s10,
                    color: text == null ? _kHint : _kValue)),
          ),
          Icon(icon, size: 14, color: _kLabel),
        ]),
      ),
    );
  }

  Widget _select({
    required String key,
    required String? value,
    required List<String> items,
    required double width,
    required ValueChanged<String> onChanged,
  }) {
    return Container(
      width: width,
      height: 24,
      padding: const EdgeInsets.only(left: 14, right: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: _border(key, light: value == null && !_missing.contains(key)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          isDense: true,
          icon: const Icon(Icons.arrow_drop_down, size: 18, color: _kLabel),
          hint: const Text('(Select)',
              style: TextStyle(fontSize: FontSize.s10, color: _kHint)),
          style: _value(),
          borderRadius: BorderRadius.circular(6),
          dropdownColor: Colors.white,
          items: [
            for (final i in items)
              DropdownMenuItem(value: i, child: Text(i, style: _value())),
          ],
          onChanged: (v) {
            if (v == null) return;
            _missing.remove(key);
            onChanged(v);
          },
        ),
      ),
    );
  }
}

/// The design's rounded buttons under the form, with a soft shadow.
class _PillButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final Color background;
  final Color foreground;
  const _PillButton({
    required this.text,
    required this.onTap,
    required this.background,
    required this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      elevation: 3,
      shadowColor: const Color(0x55000000),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: SizedBox(
          width: 158,
          height: 30,
          child: Center(
            child: Text(text,
                style: TextStyle(
                    fontSize: FontSize.s12,
                    fontWeight: FontWeight.w600,
                    color: foreground)),
          ),
        ),
      ),
    );
  }
}
