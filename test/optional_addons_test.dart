import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
    testWidgets(
      'checkout main service ' +
          main.toString() +
          ' with ' +
          (extras.isEmpty ? 'no extras' : extras.join(' and ')),
      (tester) async {
        tester.view.physicalSize = const Size(900, 1800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final gateway = FakeGateway();
        await tester.pumpWidget(
          MaterialApp(
            home: ContentsById(
              styleId: main,
              name: 'Braids',
              amount: '30000',
              gateway: gateway,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester
              .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
              .every((box) => box.value == false),
          isTrue,
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Customer name'),
          'Customer',
        );
        await tester.enterText(
          find.widgetWithText(TextFormField, 'Phone'),
          '0712345678',
        );
        Future<void> chooseWorker(int index, String worker) async {
          final field = find.byType(DropdownButtonFormField<String>).at(index);
          await tester.ensureVisible(field);
          await tester.tap(field);
          await tester.pumpAndSettle();
          await tester.tap(find.text(worker).last);
          await tester.pumpAndSettle();
        }

        await chooseWorker(1, ['Mary', 'Rose', 'John'][main - 1]);
        for (final extra in extras) {
          final toggle = find.text(extra + ' (optional)');
          await tester.ensureVisible(toggle);
          await tester.tap(toggle);
          await tester.pumpAndSettle();
          await chooseWorker(
            2 + extras.indexOf(extra),
            extra == 'Washing' ? 'Rose' : 'John',
          );
        }
        expect(
          find.text(
            'Total: TZS ' +
                ((main == 1 ? 30000 : 5000) + extras.length * 5000)
                    .toStringAsFixed(2),
          ),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text('Save order'));
        await tester.tap(find.text('Save order'));
        await tester.pumpAndSettle();
        expect(gateway.saves, 1);
        expect(gateway.submitted, [
          {'serviceId': main, 'workerId': main},
          if (extras.contains('Washing')) {'serviceId': 2, 'workerId': 2},
          if (extras.contains('Kuchambua')) {'serviceId': 3, 'workerId': 3},
        ]);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
