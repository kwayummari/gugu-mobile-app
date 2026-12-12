import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gugu/src/gateway/categories.dart';
import 'package:gugu/src/screens/models/orders/allOrders.dart';
import 'package:gugu/src/screens/models/payroll/payroll.dart';

class FakeGateway extends hairDressers {
  final services = <Map<String, dynamic>>[
    {
      'id': 1,
      'name': 'Braids',
      'service_type': 'hairdressing',
      'amount': '30000',
      'hairDresserAmount': '12000',
    },
    {
      'id': 2,
      'name': 'Washing',
      'service_type': 'washing',
      'amount': '5000',
      'hairDresserAmount': '2000',
    },
    {
      'id': 3,
      'name': 'Kuchambua',
      'service_type': 'kuchambua',
      'amount': '5000',
      'hairDresserAmount': '3000',
    },
  ];
  List<Map<String, dynamic>>? submitted;
  int saves = 0;
  String? payrollType;
  @override
  Future<dynamic> getStyles(BuildContext context) async => {
    'hairStyle': services,
  };
  @override
  Future<dynamic> getHairDresserById(BuildContext context, String id) async => {
    'hairDresser': [
      {
        'hairdresserId': int.parse(id),
        'hairDresserName': ['Mary', 'Rose', 'John'][int.parse(id) - 1],
      },
    ],
  };
  @override
  Future<dynamic> makeMultiServiceOrder(
    BuildContext context,
    String name,
    String phone,
    List<Map<String, dynamic>> items,
    String receiptNumber,
    String requestId,
  ) async {
    saves++;
    submitted = items;
    return {
      'order': {
        'id': 1,
        'receiptNumber': receiptNumber,
        'name': name,
        'phone': phone,
        'totalAmount': 40000,
        'services':
            items
                .map(
                  (item) => {
                    'serviceId': item['serviceId'],
                    'name': services[item['serviceId'] - 1]['name'],
                    'serviceType':
                        services[item['serviceId'] - 1]['service_type'],
                    'workerName':
                        ['Mary', 'Rose', 'John'][item['workerId'] - 1],
                    'amount': services[item['serviceId'] - 1]['amount'],
                  },
                )
                .toList(),
      },
    };
  }

  @override
  Future<dynamic> getPayroll(
    BuildContext context, {
    String serviceType = 'hairdressing',
    String? date,
  }) async {
    payrollType = serviceType;
    final index = ['hairdressing', 'washing', 'kuchambua'].indexOf(serviceType);
    return {
      'payroll': [
        {
          'workerName': ['Mary', 'Rose', 'John'][index],
          'totalPay': [12000, 2000, 4000][index],
          'serviceCount': 1,
        },
      ],
    };
  }
}

void main() {
  testWidgets(
    'one checkout assigns a stylist, washer and mchambuzi and produces one receipt',
    (tester) async {
      tester.view.physicalSize = const Size(900, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final gateway = FakeGateway();
      await tester.pumpWidget(
        MaterialApp(
          home: ContentsById(
            styleId: 1,
            name: 'Braids',
            amount: '30000',
            gateway: gateway,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Customer name'),
        'Test Customer',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Phone'),
        '0712345678',
      );
      Future<void> choose(int index, String text) async {
        final finder = find.byType(DropdownButtonFormField<String>).at(index);
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
        await tester.tap(find.text(text).last);
        await tester.pumpAndSettle();
      }

      await choose(1, 'Mary');
      await tester.ensureVisible(find.text('Washing (optional)'));
      await tester.tap(find.text('Washing (optional)'));
      await tester.pumpAndSettle();
      await choose(2, 'Rose');
      await tester.ensureVisible(find.text('Kuchambua (optional)'));
      await tester.tap(find.text('Kuchambua (optional)'));
      await tester.pumpAndSettle();
      await choose(3, 'John');
      await tester.ensureVisible(find.text('Save order'));
      await tester.tap(find.text('Save order'));
      await tester.pumpAndSettle();
      expect(gateway.saves, 1);
      expect(gateway.submitted, [
        {'serviceId': 1, 'workerId': 1},
        {'serviceId': 2, 'workerId': 2},
        {'serviceId': 3, 'workerId': 3},
      ]);
      expect(find.text('Order saved'), findsOneWidget);
      expect(find.text('Print receipt'), findsOneWidget);
      expect(find.text('Total: TZS 40000.00'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('payroll tabs request the matching service category', (
    tester,
  ) async {
    final gateway = FakeGateway();
    await tester.pumpWidget(MaterialApp(home: Payroll(gateway: gateway)));
    await tester.pumpAndSettle();
    expect(gateway.payrollType, 'hairdressing');
    expect(find.text('Mary'), findsOneWidget);
    await tester.tap(find.text('Washers'));
    await tester.pumpAndSettle();
    expect(gateway.payrollType, 'washing');
    expect(find.text('Rose'), findsOneWidget);
    expect(find.text('Mary'), findsNothing);
    await tester.tap(find.text('Wachambuzi'));
    await tester.pumpAndSettle();
    expect(gateway.payrollType, 'kuchambua');
    expect(find.text('John'), findsOneWidget);
    expect(find.text('Rose'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
