import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fcsit_hubspace/main.dart';

const testSpaces = <Space>[
  Space(
    id: 'T01',
    name: 'T01',
    status: 'Available',
    capacity: 8,
    type: 'Table',
  ),
  Space(id: 'T02', name: 'T02', status: 'Occupied', capacity: 8, type: 'Table'),
  Space(
    id: 'T03',
    name: 'T03',
    status: 'Available',
    capacity: 8,
    type: 'Table',
  ),
  Space(
    id: 'T04',
    name: 'T04',
    status: 'Maintenance',
    capacity: 8,
    type: 'Table',
  ),
  Space(
    id: 'T05',
    name: 'T05',
    status: 'Available',
    capacity: 4,
    type: 'Table',
  ),
  Space(id: 'T06', name: 'T06', status: 'Occupied', capacity: 4, type: 'Table'),
  Space(id: 'T07', name: 'T07', status: 'Reserved', capacity: 4, type: 'Table'),
  Space(
    id: 'T08',
    name: 'T08',
    status: 'Available',
    capacity: 4,
    type: 'Table',
  ),
  Space(
    id: 'T09',
    name: 'T09',
    status: 'Available',
    capacity: 4,
    type: 'Table',
  ),
];

void main() {
  testWidgets('Space availability screen loads', (WidgetTester tester) async {
    await tester.pumpWidget(const HubSpaceApp(initialSpaces: testSpaces));

    expect(find.text('Space Availability'), findsOneWidget);
    expect(find.text('5 of 9 tables available'), findsOneWidget);
    expect(find.text('Floor plan'), findsOneWidget);
  });

  testWidgets('Capacity and Status filters are displayed', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HubSpaceApp(initialSpaces: testSpaces));

    expect(find.text('Minimum capacity'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Type'), findsNothing);
    expect(find.text('List View'), findsNothing);
  });

  testWidgets('Capacity filter displays suitable tables', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const HubSpaceApp(initialSpaces: testSpaces));

    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('5').last);
    await tester.pumpAndSettle();

    expect(find.text('4 found'), findsOneWidget);
    expect(find.text('T01'), findsOneWidget);
    expect(find.text('T04'), findsOneWidget);
  });
}
