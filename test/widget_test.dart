import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gugu/main.dart';
import 'package:gugu/src/utils/constants/app_const.dart';

void main() {
  testWidgets('app starts at login with pink accents and neutral surfaces', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    dotenv.testLoad(fileInput: 'API_SERVER=http://127.0.0.1:9/api/');
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('LOGIN'), findsOneWidget);
    expect(
      find.widgetWithText(TextFormField, 'Email or Phone'),
      findsOneWidget,
    );
    final theme = Theme.of(tester.element(find.byType(TextFormField).first));
    expect(theme.colorScheme.primary.toARGB32(), AppConst.primary.toARGB32());
    expect(theme.colorScheme.surface, Colors.white);
    expect(theme.scaffoldBackgroundColor, Colors.white);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
  });

  testWidgets('login switches language and saves the preference', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    dotenv.testLoad(fileInput: 'API_SERVER=http://127.0.0.1:9/api/');
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kiswahili').last);
    await tester.pumpAndSettle();
    expect(find.text('INGIA'), findsOneWidget);
    expect(find.text('Barua pepe au simu'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('app_language'), 'sw');
    expect(tester.takeException(), isNull);
  });
}
