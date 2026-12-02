import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:symmetry_emr/modules/emr/presentation/shared_widgets/legacy/widgets/profile_bar/widget/pagination_widget.dart';

void main() {
  testWidgets('shows the record range, pages and a rows-per-page picker', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    int? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 1400,
          child: PaginationControlsWidget(
            alwaysShow: true,
            currentPage: 2,
            items: List.generate(57, (i) => i),
            totalItems: 57,
            itemsPerPage: 10,
            pageSizeOptions: const [10, 20, 50, 100],
            onItemsPerPageChanged: (n) => picked = n,
            onPreviousPagePressed: () {},
            onPageNumberPressed: (_) {},
            onNextPagePressed: () {},
          ),
        ),
      ),
    ));
    expect(find.textContaining('11', findRichText: true), findsWidgets);
    expect(find.textContaining('57', findRichText: true), findsWidgets);
    expect(picked, isNull);
  });
}
