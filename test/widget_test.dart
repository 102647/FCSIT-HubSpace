import 'package:flutter_test/flutter_test.dart';
import 'package:fcsit_hubspace/main.dart';

void main() {
  testWidgets('Space availability screen loads correctly',
      (WidgetTester tester) async {
    await tester.pumpWidget(const HubSpaceApp());

    expect(find.text('FCSIT HubSpace'), findsOneWidget);
    expect(find.text('Space Availability'), findsOneWidget);
    expect(find.text('6 of 10 spaces available'), findsOneWidget);
    expect(find.text('Floor Plan'), findsOneWidget);
    expect(find.text('List View'), findsOneWidget);
    expect(find.text('T01'), findsOneWidget);
  });
}
