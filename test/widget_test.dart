import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:movana/core/utils/movana_helpers.dart';

void main() {
  testWidgets('buildCategoryBadges renders multi-discipline pills and respects maxBadges', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              MovanaHelpers.buildCategoryBadges(['Cycling', 'Yoga', 'Pilates']),
              MovanaHelpers.buildCategoryBadges(
                ['Recovery', 'Sauna', 'Box'],
                maxBadges: 2,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Cycling'), findsOneWidget);
    expect(find.text('Yoga'), findsOneWidget);
    expect(find.text('Pilates'), findsOneWidget);

    expect(find.text('Recovery'), findsOneWidget);
    expect(find.text('Sauna'), findsOneWidget);
    expect(find.text('Box'), findsNothing);
  });

  testWidgets('DateSlashInputFormatter formats typed digits into DD/MM/YYYY', (
    WidgetTester tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextField(
            controller: controller,
            inputFormatters: [DateSlashInputFormatter()],
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), '04101991');
    await tester.pump();

    expect(controller.text, '04/10/1991');
    expect(find.text('04/10/1991'), findsOneWidget);
  });
}
