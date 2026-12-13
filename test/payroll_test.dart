import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gugu/src/api/apis.dart';
import 'package:gugu/src/gateway/categories.dart';
import 'package:gugu/src/gateway/payroll_response.dart';
import 'package:gugu/src/screens/models/payroll/payroll.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'multi_service_order_test.dart' show FakeGateway;

class PayrollApi extends Api {
  Map<String, dynamic>? payload;
  bool? preserved;
  @override
  Future<dynamic> post(
    BuildContext context,
    String endPoint,
    Map<String, dynamic> data, {
    bool returnErrorResponse = false,
  }) async {
    expect(endPoint, 'getPayroll');
    payload = data;
    preserved = returnErrorResponse;
    return http.Response(
      jsonEncode({
        'serviceType': data['serviceType'],
        'payroll': [
          {'workerName': 'Washer', 'totalPay': '2000.00'},
        ],
      }),
      200,
    );
  }
}

class FailingPayroll extends FakeGateway {
  @override
  Future<dynamic> getPayroll(
    BuildContext context, {
    String serviceType = 'hairdressing',
    String? date,
  }) async {
    throw Exception('Unable to load payroll.');
  }
}

class WorkerDetailGateway extends FakeGateway {
  @override
  Future<dynamic> getPayroll(
    BuildContext context, {
    String serviceType = 'hairdressing',
    String? date,
  }) async => {
    'payroll': [
      {
        'workerId': 7,
        'workerName': 'Mary',
        'serviceCount': 1,
        'totalPay': 2000,
      },
    ],
  };

  @override
  Future<Map<String, dynamic>> getWorkerServices(
    BuildContext context, {
    required String workerId,
    required String serviceType,
    required String date,
    required int offset,
  }) async {
    expect(workerId, '7');
    expect(serviceType, 'hairdressing');
    expect(DateTime.tryParse(date), isNotNull);
    expect(offset, 0);
    return {
      'services': [
        {
          'customerName': 'Amina',
          'serviceName': 'Braids',
          'receiptNumber': '419000',
          'date': date,
          'payable': 2000,
        },
      ],
      'hasMore': false,
    };
  }
}

void main() {
  testWidgets('View opens customer services on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(home: Payroll(gateway: WorkerDetailGateway())),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
    final amount = find.text('2,000');
    final action = find.byTooltip('View');
    expect(find.text('TZS 2,000'), findsOneWidget);
    expect(
      tester.getCenter(amount).dx,
      greaterThan(tester.getCenter(find.text('Mary')).dx),
    );
    expect(
      tester.getCenter(action).dx,
      greaterThan(tester.getCenter(amount).dx),
    );
    expect(
      tester.getCenter(action).dy,
      closeTo(tester.getCenter(amount).dy, 1),
    );
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('Amina'), findsOneWidget);
    expect(find.textContaining('Braids · 419000'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  test('failed and malformed payroll responses never become empty payroll', () {
    for (final code in [400, 403, 500]) {
      expect(
        () => decodePayrollResponse(
          code,
          jsonEncode({'message': 'Payroll failed'}),
          'washing',
        ),
        throwsA(
          predicate((error) => error.toString().contains('Payroll failed')),
        ),
      );
    }
    for (final body in [
      'bad json',
      'null',
      '{}',
      '{"payroll":null}',
      '{"payroll":[4]}',
    ]) {
      expect(
        () => decodePayrollResponse(200, body, 'washing'),
        throwsException,
      );
    }
  });
  test(
    'category responses are validated and real empty results stay empty',
    () {
      for (final type in ['hairdressing', 'washing', 'kuchambua']) {
        final result = decodePayrollResponse(
          200,
          jsonEncode({'serviceType': type, 'payroll': []}),
          type,
        );
        expect(result['payroll'], isEmpty);
      }
      expect(
        () => decodePayrollResponse(
          200,
          '{"serviceType":"hairdressing","payroll":[]}',
          'washing',
        ),
        throwsException,
      );
      expect(
        () => decodePayrollResponse(200, '{"payroll":[]}', 'kuchambua'),
        throwsException,
      );
      expect(
        decodePayrollResponse(200, '{"payroll":[]}', 'hairdressing')['payroll'],
        isEmpty,
      );
    },
  );
  testWidgets(
    'payroll gateway sends signed-in scope, date and requested category',
    (tester) async {
      SharedPreferences.setMockInitialValues({'companyId': '7', 'branch': '9'});
      late BuildContext context;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (value) {
              context = value;
              return const SizedBox();
            },
          ),
        ),
      );
      final api = PayrollApi();
      final gateway = hairDressers()..api = api;
      final result = await gateway.getPayroll(
        context,
        serviceType: 'washing',
        date: '2026-12-12',
      );
      expect(api.payload, {
        'companyId': '7',
        'branchId': '9',
        'serviceType': 'washing',
        'date': '2026-12-12',
      });
      expect(api.preserved, isTrue);
      expect(result['payroll'][0]['workerName'], 'Washer');
    },
  );
  testWidgets('payroll uses white surfaces and switches data after a search', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          scaffoldBackgroundColor: Colors.pink,
          colorScheme: ColorScheme.fromSeed(
            seedColor: Colors.pink,
          ).copyWith(surface: Colors.pink),
        ),
        home: Payroll(gateway: FakeGateway()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
      Colors.white,
    );
    expect(
      tester.widget<AppBar>(find.byType(AppBar)).backgroundColor,
      Colors.white,
    );
    expect(
      Theme.of(tester.element(find.byType(TabBar))).colorScheme.surface,
      Colors.white,
    );
    expect(find.text('Mary'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Mary');
    await tester.tap(find.text('Washers'));
    await tester.pumpAndSettle();
    expect(find.text('Rose'), findsOneWidget);
    expect(find.text('Mary'), findsNothing);
    await tester.tap(find.text('Wachambuzi'));
    await tester.pumpAndSettle();
    expect(find.text('John'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'payroll errors show unavailable and retry instead of zero totals',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: Payroll(gateway: FailingPayroll())),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Total payable: Unavailable'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.textContaining('No hairdressers payroll'), findsNothing);
      expect(find.textContaining('TZS 0.00'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
