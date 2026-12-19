import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:fcsit_hubspace/providers/hub_management_provider.dart';
import 'package:fcsit_hubspace/screens/secretariat/secretariat_dashboard_screen.dart';

import '../unit/secretariat_dashboard_test.dart';

void main() {
  testWidgets(
    'SecretariatDashboardScreen renders KPIs and toggles Hub status',
    (WidgetTester tester) async {
      final fakeRepo = FakeHubRepository();

      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => HubManagementProvider(repository: fakeRepo),
          child: const MaterialApp(
            home: SecretariatDashboardScreen(
              secretariatUid: 'sec_102647',
              secretariatName: 'Secretariat Dhika',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('FCSIT Hub is OPEN'), findsOneWidget);
      expect(find.text('6 / 12'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);

      // Toggle Hub closed
      await tester.tap(find.byKey(const Key('hub_open_switch')));
      await tester.pumpAndSettle();

      expect(find.text('FCSIT Hub is CLOSED'), findsOneWidget);
    },
  );
}
