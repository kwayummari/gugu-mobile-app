import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:gugu/src/api/apis.dart';

void main() {
  testWidgets('API actions make one direct request and keep authentication', (
    tester,
  ) async {
    dotenv.testLoad(fileInput: 'API_SERVER=https://example.test/api/');
    SharedPreferences.setMockInitialValues({'authToken': 'test-session'});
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
    var requests = 0;
    final client = MockClient((request) async {
      requests++;
      expect(request.url.host, 'example.test');
      expect(request.method, 'POST');
      expect(request.headers['authorization'], 'Bearer test-session');
      expect(request.bodyFields, {'companyId': '1'});
      return http.Response('{"payroll":[]}', 200);
    });
    final previous = Api.baseUrl;
    Api.baseUrl = 'https://example.test/api/';
    addTearDown(() {
      Api.baseUrl = previous;
      client.close();
    });
    final api = Api(client: client);
    final response = await api.post(context, 'getPayroll', {
      'companyId': '1',
    }, returnErrorResponse: true);
    expect(response.statusCode, 200);
    expect(requests, 1);
  });
}
