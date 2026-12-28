// Dose types of a medication: tablet, puff, mL… (pure rules, no widgets, no
// API). Backend: docs/medication-dose-type-backend-spec.md, item 2.

/// One choice of the dose type dropdown.
class DoseType {
  const DoseType(this.code, this.label, [String? plural]) : plural = plural ?? label;

  /// What the backend saves, for example `tablet` or `ml`.
  final String code;

  /// What the clinician sees, for example "tablet" or "mL".
  final String label;

  /// The label for more than one: "tablets". Units stay the same ("mL").
  final String plural;

  /// A `{code, label}` of the API. A code this app does not know yet keeps the
  /// label it came with.
  static DoseType? fromJson(dynamic json) {
    if (json is! Map) return null;
    final code = '${json['code'] ?? ''}'.trim();
    if (code.isEmpty) return null;
    final label = '${json['label'] ?? ''}'.trim();
    return doseTypeOf(code) ?? DoseType(code, label.isEmpty ? code : label);
  }

  static List<DoseType> listFrom(dynamic json) => [
        if (json is List)
          for (final e in json)
            if (DoseType.fromJson(e) case final DoseType t) t,
      ];

  @override
  bool operator ==(Object other) => other is DoseType && other.code == code;

  @override
  int get hashCode => code.hashCode;
}

/// Every dose type, in the order they are offered. Used for a medication that
/// is not in the medication list, and until the backend has that list.
const List<DoseType> kDoseTypes = [
  DoseType('tablet', 'tablet', 'tablets'),
  DoseType('capsule', 'capsule', 'capsules'),
  DoseType('puff', 'puff', 'puffs'),
  DoseType('spray', 'spray', 'sprays'),
  DoseType('drop', 'drop', 'drops'),
  DoseType('ml', 'mL'),
  DoseType('unit', 'units'),
  DoseType('mg', 'mg'),
  DoseType('mcg', 'mcg'),
  DoseType('g', 'g'),
  DoseType('meq', 'mEq'),
  DoseType('patch', 'patch', 'patches'),
  DoseType('application', 'application', 'applications'),
  DoseType('suppository', 'suppository', 'suppositories'),
  DoseType('packet', 'packet', 'packets'),
  DoseType('lozenge', 'lozenge', 'lozenges'),
  DoseType('film', 'film', 'films'),
  DoseType('piece', 'piece', 'pieces'),
  DoseType('pad', 'pad', 'pads'),
  DoseType('insert', 'insert', 'inserts'),
  DoseType('enema', 'enema', 'enemas'),
  DoseType('l_min', 'L/min'),
  DoseType('each', 'each'),
];

DoseType? doseTypeOf(String code) {
  for (final t in kDoseTypes) {
    if (t.code == code) return t;
  }
  return null;
}

/// A dose as the clinician enters it: an amount and its type. [type] is null
/// for a dose that is only text ("per sliding scale").
typedef Dose = ({String amount, DoseType? type});

const String _kNumber = r'(?:\d+ \d+/\d+|\d+/\d+|\d[\d,]*(?:\.\d+)?|\.\d+)';
final RegExp _amount = RegExp('^($_kNumber)(?:\\s*[-–]\\s*($_kNumber))?\$');
final RegExp _amountAndType =
    RegExp('^($_kNumber(?:\\s*[-–]\\s*$_kNumber)?)\\s*([A-Za-z][A-Za-z/]*)\$');

double _valueOf(String number) {
  var total = 0.0;
  for (final part in number.replaceAll(',', '').split(' ')) {
    final f = part.split('/');
    total += f.length == 2
        ? (double.tryParse(f[0]) ?? 0) / (double.tryParse(f[1]) ?? double.infinity)
        : double.tryParse(part) ?? 0;
  }
  return total;
}

/// ".5" -> "0.5", "5.0" -> "5", "5,000" -> "5000": a missing or an extra zero
/// can be read as ten times the dose.
String _cleanNumber(String number) {
  if (number.contains('/')) return number;
  var n = number.replaceAll(',', '');
  if (n.startsWith('.')) n = '0$n';
  if (n.contains('.')) n = n.replaceFirst(RegExp(r'\.?0+$'), '');
  return n;
}

/// The cleaned amount when [text] is a number or a range ("1", "0.5", "1/2",
/// "1 1/2", "1-2"), else null.
String? doseAmountOf(String text) {
  final m = _amount.firstMatch(text.trim());
  if (m == null) return null;
  final to = m.group(2);
  return [_cleanNumber(m.group(1)!), if (to != null) _cleanNumber(to)].join('-');
}

/// Whether every number of a cleaned [amount] is above zero.
bool doseAmountIsPositive(String amount) =>
    amount.split('-').every((n) => _valueOf(n) > 0);

/// The amount and type of a dose saved as text, only when the WHOLE text is
/// one amount and one known type ("2 Tablets", "40 mg"). Never a guess.
({String amount, DoseType type})? parseDose(String text) {
  final m = _amountAndType.firstMatch(text.trim());
  if (m == null) return null;
  final amount = doseAmountOf(m.group(1)!);
  final word = m.group(2)!.toLowerCase();
  if (amount == null) return null;
  for (final t in kDoseTypes) {
    if (word == t.label.toLowerCase() || word == t.plural.toLowerCase() || word == t.code) {
      return (amount: amount, type: t);
    }
  }
  return null;
}

/// "1 tablet", "0.5 tablet", "1-2 tablets", "5 mL".
String doseText(String amount, DoseType type) {
  final last = amount.split('-').last;
  return '$amount ${_valueOf(last) > 1 ? type.plural : type.label}';
}

/// Whether two dose texts are the same dose, also when written differently
/// ("1 Tablet" and "1 tablet"): not a change, so no new order.
bool sameDose(String a, String b) {
  if (a.trim() == b.trim()) return true;
  final x = parseDose(a), y = parseDose(b);
  return x != null && y != null && x.amount == y.amount && x.type == y.type;
}

/// One row of `GET /drugs/search`.
class DrugOption {
  const DrugOption({required this.name, this.rxcui, this.doseTypes = const []});

  final String name;

  /// The public id of the medication; null for a name only this agency uses.
  final String? rxcui;

  /// Empty when the backend does not send them yet: every type is offered.
  final List<DoseType> doseTypes;

  static List<DrugOption> listFrom(dynamic json) => [
        if (json is List)
          for (final e in json)
            if (e is Map && '${e['name'] ?? ''}'.trim().isNotEmpty)
              DrugOption(
                name: '${e['name']}',
                rxcui: e['rxcui'] == null || '${e['rxcui']}'.isEmpty ? null : '${e['rxcui']}',
                doseTypes: DoseType.listFrom(e['doseTypes']),
              ),
      ];
}
