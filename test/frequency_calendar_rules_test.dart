import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/widgets/popup/frequency_calendar_rules.dart';

void main() {
  test('only the Physician Order\'s Edit Frequencies opens the calendar', () {
    expect(isEditFrequencies('Edit Frequencies'), isTrue);
    expect(isEditFrequencies('<b>Edit Frequencies</b> '), isTrue);
    expect(isEditFrequencies('Edit Medications'), isFalse);
    expect(isEditFrequencies('Add a New Discipline'), isFalse);
  });

  test('reads the scheduled visit date from the detail', () {
    expect(scheduledDateIn('Visit scheduled for 12/22/2026'), DateTime(2026, 12, 22));
    expect(scheduledDateIn('New visit scheduled for 1/5/27.'), DateTime(2027, 1, 5));
    expect(scheduledDateIn('Edit Frequencies'), isNull);
    expect(scheduledDateIn('02/31/2026'), isNull);
  });

  test('keeps the scheduled visit as the detail, else notes the review', () {
    expect(editFrequenciesDetail('Visit scheduled for 12/22/2026'), 'Visit scheduled for 12/22/2026');
    expect(editFrequenciesDetail('Edit Frequencies'), 'Reviewed on the patient calendar');
    expect(editFrequenciesDetail(' '), 'Reviewed on the patient calendar');
  });

  test('reads "Add Frequency" until something is added', () {
    String on(bool? has, [String detail = '']) =>
        frequencyOptionLabel('Edit Frequencies', hasFrequency: has, detail: detail);
    expect(on(false), 'Add Frequency');
    expect(on(false, 'Reviewed on the patient calendar'), 'Add Frequency');
    expect(on(false, 'Visit scheduled for 12/22/2026'), 'Edit Frequencies');
    expect(on(true), 'Edit Frequencies');
    expect(on(null), 'Edit Frequencies'); // not known
    expect(frequencyOptionLabel('Edit Medications', hasFrequency: false), 'Edit Medications');
  });
}
