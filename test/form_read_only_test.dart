import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/oasis_form_builder/helpers/form_read_only.dart';

void main() {
  test('only the clinician who created a Pending document can edit it', () {
    expect(canEditForm(status: 'ASSIGNED_TO_CLINICIAN', ownerEmployeeId: 7, myEmployeeId: 7), isTrue);
    expect(canEditForm(status: 'SENT_FOR_CORRECTION', ownerEmployeeId: 7, myEmployeeId: 7), isTrue);
    expect(canEditForm(status: 'ASSIGNED_TO_CLINICIAN', ownerEmployeeId: 8, myEmployeeId: 7), isFalse);
    expect(canEditForm(status: 'QA_APPROVED', ownerEmployeeId: 7, myEmployeeId: 7), isFalse);
    expect(canEditForm(status: 'SUBMITTED_BY_CLINICIAN', ownerEmployeeId: 7, myEmployeeId: 7), isFalse);
    expect(canEditForm(status: 'ASSIGNED_TO_CLINICIAN', ownerEmployeeId: 0, myEmployeeId: 0), isFalse);
  });

  test('the view-only reason names who created it, or that it is done', () {
    expect(viewOnlyReason(status: 'ASSIGNED_TO_CLINICIAN', ownerEmployeeId: 7, myEmployeeId: 7), isNull);
    expect(viewOnlyReason(status: 'ASSIGNED_TO_CLINICIAN', ownerEmployeeId: 8, myEmployeeId: 7, ownerName: 'Sofia Patel'),
        'This document was created by Sofia Patel.');
    expect(viewOnlyReason(status: 'QA_APPROVED', ownerEmployeeId: 7, myEmployeeId: 7),
        'This document is no longer Pending.');
  });

  testWidgets('a view-only document cannot be tapped but still scrolls', (tester) async {
    var taps = 0;
    final controller = ScrollController();
    await tester.pumpWidget(MaterialApp(
      home: FormReadOnly(
        reason: 'This document is no longer Pending.',
        child: Builder(
          builder: (context) => Column(children: [
            const FormViewOnlyBanner(),
            Expanded(
              child: ListView(
                controller: controller,
                children: lockedForView(context, [
                  for (var i = 0; i < 30; i++)
                    SizedBox(height: 60, child: TextButton(onPressed: () => taps++, child: Text('Row $i'))),
                ]),
              ),
            ),
          ]),
        ),
      ),
    ));
    // The bar only says "View Only"; the reason is its tooltip.
    expect(find.text('View Only'), findsOneWidget);
    expect(find.text('This document is no longer Pending.'), findsNothing);
    await tester.tap(find.text('Row 0'), warnIfMissed: false);
    expect(taps, 0);
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pump();
    expect(controller.offset, greaterThan(0));
  });
}
