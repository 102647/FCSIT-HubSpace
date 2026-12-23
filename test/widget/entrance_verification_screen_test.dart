import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fcsit_hubspace/models/entrance_record.dart';
import 'package:fcsit_hubspace/providers/entrance_provider.dart';
import 'package:fcsit_hubspace/screens/secretariat/entrance_verification_screen.dart';

import '../unit/entrance_verification_test.dart';

void main() {
  testWidgets('Secretariat can look up matric number and grant entry', (
    WidgetTester tester,
  ) async {
    final fakeRepo = FakeEntranceRepository();
    fakeRepo.bookings['BK-777'] = VerifiableBooking(
      bookingId: 'BK-777',
      matricNumber: '102647',
      studentName: 'Dhika Danisha',
      spaceId: 'SP-01',
      spaceName: 'Maker Corner',
      status: 'confirmed',
      startTime: DateTime.now().subtract(const Duration(minutes: 5)),
      endTime: DateTime.now().add(const Duration(hours: 1)),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => EntranceProvider(repository: fakeRepo),
        child: const MaterialApp(
          home: EntranceVerificationScreen(
            secretariatUid: 'sec_102647',
            secretariatName: 'Secretariat Dhika',
          ),
        ),
      ),
    );

    // Enter matric number and tap lookup button
    await tester.enterText(
      find.byKey(const Key('verification_search_field')),
      '102647',
    );
    await tester.tap(find.byKey(const Key('verify_lookup_button')));
    await tester.pumpAndSettle();

    expect(find.text('Eligible for Entry'), findsOneWidget);
    expect(find.textContaining('Dhika Danisha'), findsOneWidget);

    // Scroll Grant Entry button into the 800x600 test viewport and tap it
    final grantBtn = find.byKey(const Key('grant_entry_button'));
    await tester.ensureVisible(grantBtn);
    await tester.pumpAndSettle();
    await tester.tap(grantBtn);
    await tester.pumpAndSettle();

    expect(find.text('Entry GRANTED and logged.'), findsOneWidget);
    expect(fakeRepo.logs.length, 1);
  });
}
