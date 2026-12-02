import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/app/services/time/clinic_time.dart';

void main() {
  test('a UTC visit time keeps its wall-clock fields', () {
    final t = ClinicTime.parse('2026-11-25T07:00:00.000Z')!;
    expect([t.year, t.month, t.day, t.hour, t.minute], [2026, 11, 25, 7, 0]);
    expect(t.isUtc, isFalse);
  });

  test('a late visit stays on its own day', () {
    final t = ClinicTime.parse('2026-11-25T23:30:00Z')!;
    expect([t.day, t.hour, t.minute], [25, 23, 30]);
  });

  test('empty and malformed input is null', () {
    expect(ClinicTime.parse(null), isNull);
    expect(ClinicTime.parse(''), isNull);
    expect(ClinicTime.parse('nonsense'), isNull);
  });

  test('toWire is the inverse of parse', () {
    const wire = '2026-11-25T18:15:00.000Z';
    expect(ClinicTime.toWire(ClinicTime.parse(wire)!), wire);
    expect(ClinicTime.toWire(DateTime(2026, 1, 2, 7, 5)), '2026-01-02T07:05:00.000Z');
  });

  test('ymd and time12', () {
    expect(ClinicTime.ymd(DateTime(2026, 3, 4)), '2026-03-04');
    expect(ClinicTime.time12(DateTime(2026, 3, 4, 0, 5)), '12:05 AM');
    expect(ClinicTime.time12(DateTime(2026, 3, 4, 13, 30)), '1:30 PM');
    expect(ClinicTime.time12(null), '--');
  });
}
