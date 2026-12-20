import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fcsit_hubspace/main.dart';

void main() {
  testWidgets('Space availability screen loads', (WidgetTester tester) async {
    await tester.pumpWidget(const HubSpaceApp());

    expect(find.text('Space Availability'), findsOneWidget);
    expect(find.text('5 of 9 tables available'), findsOneWidget);
    expect(find.text('Floor plan'), findsOneWidget);
  });

  testWidgets('Capacity and Status filters are displayed', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HubSpaceApp());

    expect(find.text('Minimum capacity'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Type'), findsNothing);
    expect(find.text('List View'), findsNothing);
  });

  testWidgets('Capacity filter displays suitable tables', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HubSpaceApp());

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('5').last);
    await tester.pumpAndSettle();

    expect(find.text('4 found'), findsOneWidget);
    expect(find.text('T01'), findsOneWidget);
    expect(find.text('T04'), findsOneWidget);
  });
}
