import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/forms/evaluation/supervisory_note/static_widgets/supervisory_name_slot.dart';

void main() {
  test('wide card: Name box starts at 66% of the card', () {
    final slot = supervisoryNameSlot(1500)!;
    expect(slot.left, closeTo(990, 0.01));
    expect(slot.width, closeTo(420, 0.01));
  });

  test(
      'narrower card (Comments open): Name box moves right, clear of LVN / HHA',
      () {
    final slot = supervisoryNameSlot(720)!;
    expect(slot.left, greaterThan(720 * supervisoryLabelFraction + 190));
    expect(slot.left + slot.width, lessThanOrEqualTo(720));
    expect(slot.width, greaterThanOrEqualTo(200));
  });

  test('too narrow: Name goes on its own line', () {
    expect(supervisoryNameSlot(620), isNull);
  });
}
