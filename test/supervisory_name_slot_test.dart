import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/supervisory_note/static_widgets/supervisory_name_slot.dart';

void main() {
  test('wide card: Name box at 72% (room for the Name label)', () {
    final slot = supervisoryNameSlot(1500)!;
    expect(slot.left, closeTo(1080, 0.01));
    expect(slot.width, closeTo(1500 * 0.26, 0.01));
  });

  test('narrower card (Comments open): Name box moves right, clear of LVN / HHA', () {
    final slot = supervisoryNameSlot(1050)!;
    expect(slot.left, greaterThan(1050 * 4 / 9 + 330));
    expect(slot.left + slot.width, lessThanOrEqualTo(1050));
    expect(slot.width, greaterThanOrEqualTo(200));
  });

  test('too narrow: Name goes on its own line', () {
    expect(supervisoryNameSlot(900), isNull);
  });
}
