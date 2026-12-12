import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gugu/src/screens/models/settings/settings.dart';
import 'package:gugu/src/utils/routes/route-names.dart';
import 'package:gugu/src/widgets/app_detail_card.dart';
import 'package:gugu/src/widgets/app_listTile.dart';

void main() {
  testWidgets(
    'account uses real session data and shared components, and signs out cleanly',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'name': 'Verified Manager',
        'email': 'manager@example.test',
        'phone': '0712345678',
        'authToken': 'session',
        'id': '1',
      });
      await tester.pumpWidget(
        MaterialApp(
          home: const Settings(),
          routes: {
            RouteNames.login: (_) => const Scaffold(body: Text('Signed out')),
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppDetailCard), findsOneWidget);
      expect(find.byType(AppListTile), findsNWidgets(2));
      expect(find.text('Verified Manager'), findsOneWidget);
      expect(find.text('manager@example.test'), findsOneWidget);
      expect(find.text('0712345678'), findsOneWidget);
      expect(find.textContaining('archive'), findsNothing);
      await tester.ensureVisible(find.text('Sign Out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.text('Signed out'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('authToken'), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
