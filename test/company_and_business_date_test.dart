import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gugu/src/api/apis.dart';
import 'package:gugu/src/gateway/dropdown-service.dart';
import 'package:gugu/src/utils/business_date.dart';

void main() {
  test(
    'business dates use the 08:00 EAT cutoff and ignore device timezone',
    () {
      expect(
        salonBusinessDate(DateTime.parse('2026-12-12T04:59:59Z')),
        DateTime(2026, 12, 11),
      );
      expect(
        salonBusinessDate(DateTime.parse('2026-12-12T05:00:00Z')),
        DateTime(2026, 12, 12),
      );
      expect(
        salonBusinessDate(DateTime.parse('2026-12-12T07:00:00+02:00')),
        DateTime(2026, 12, 12),
      );
    },
  );
  testWidgets('expense choices use the signed-in company and branch', (
    tester,
  ) async {
    dotenv.testLoad(fileInput: 'API_SERVER=https://example.test/api/');
    SharedPreferences.setMockInitialValues({
      'companyId': '2',
      'branch': '9',
      'authToken': 'fixture',
    });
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
    final client = MockClient((request) async {
      expect(request.bodyFields, {'companyId': '2', 'branchId': '9'});
      expect(request.headers['authorization'], 'Bearer fixture');
      return http.Response(
        '{"data":[{"id":7,"name":"Company 2 expense"}]}',
        200,
      );
    });
    final previous = Api.baseUrl;
    Api.baseUrl = 'https://example.test/api/';
    addTearDown(() {
      Api.baseUrl = previous;
      client.close();
    });
    final result = await dropdownService(
      api: Api(client: client),
    ).dropdownPost(context, 'getExpenses');
    expect(result['data'][0]['id'], 7);
  });
}
