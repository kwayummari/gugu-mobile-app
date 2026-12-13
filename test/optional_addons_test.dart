import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gugu/src/widgets/app_button.dart';
import 'package:gugu/src/functions/moneyFormatter.dart';
import 'package:gugu/src/screens/models/orders/allOrders.dart';
import 'multi_service_order_test.dart' show FakeGateway;

void main() {
  for (final configuration in <Map<String, dynamic>>[
    {'main': 1, 'extras': <String>[]},
    {
      'main': 1,
      'extras': ['Washing'],
    },
    {
      'main': 1,
      'extras': ['Kuchambua'],
    },
    {
      'main': 1,
      'extras': ['Washing', 'Kuchambua'],
    },
    {'main': 2, 'extras': <String>[]},
    {'main': 3, 'extras': <String>[]},
    {
      'main': 2,
      'extras': ['Kuchambua'],
    },
  ]) {
    final main = configuration['main'] as int;
    final extras = List<String>.from(configuration['extras']);
    testWidgets('staged checkout main $main with $extras', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = FakeGateway();
      await tester.pumpWidget(
        MaterialApp(
          home: ContentsById(
            styleId: main,
            name: 'Service',
            amount: '5000',
            gateway: gateway,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        if (find.text(label).evaluate().isEmpty) {
          await tester.scrollUntilVisible(
            find.text(label),
            180,
            scrollable: find.byType(Scrollable).first,
          );
        }
        final finder = find.text(label).last;
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      expect(find.widgetWithText(TextFormField, 'Customer name'), findsNothing);
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(
        tester
            .widget<AppButton>(find.widgetWithText(AppButton, 'Continue'))
            .onPress,
        isNull,
      );
      await tap(['Mary', 'Rose', 'John'][main - 1]);
      await tap('Continue');
      expect(find.text('Extra services'), findsOneWidget);
      expect(
        tester
            .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
            .every((box) => box.value == false),
        isTrue,
      );
      for (final extra in extras) {
        await tap('$extra (optional)');
        expect(
          tester
              .widget<AppButton>(find.widgetWithText(AppButton, 'Continue'))
              .onPress,
          isNull,
        );
        await tap(extra == 'Washing' ? 'Rose' : 'John');
      }
      expect(gateway.saves, 0);
      expect(find.widgetWithText(TextFormField, 'Customer name'), findsNothing);
      expect(
        find.text(
          'Total: ${formatMoney((main == 1 ? 30000 : 5000) + extras.length * 5000)}',
        ),
        findsOneWidget,
      );
      await tap('Continue');
      expect(find.text('Customer details'), findsOneWidget);
      await tap('Review order');
      expect(find.text('Enter the customer name'), findsOneWidget);
      expect(gateway.saves, 0);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Customer name'),
        'Customer',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone'),
        '0712345678',
      );
      await tap('Review order');
      expect(find.text('Customer: Customer'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(gateway.saves, 0);
      await tap('Cancel');
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        tester
            .widget<TextFormField>(
              find.widgetWithText(TextFormField, 'Customer name'),
            )
            .controller!
            .text,
        'Customer',
      );
      await tap('Review order');
      await tap('Confirm order');
      expect(gateway.saves, 1);
      expect(gateway.submitted, [
        {'serviceId': main, 'workerId': main},
        if (extras.contains('Washing')) {'serviceId': 2, 'workerId': 2},
        if (extras.contains('Kuchambua')) {'serviceId': 3, 'workerId': 3},
      ]);
      expect(find.text('Order saved'), findsOneWidget);
      expect(find.text('Print receipt'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
