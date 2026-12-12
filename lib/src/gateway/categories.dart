import 'dart:convert';
import 'payroll_response.dart';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:gugu/src/api/apis.dart';
import 'package:gugu/src/utils/session.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class hairDressers {
  Api api = Api();

  Future getHairDresser(BuildContext context) async {
    final data = {
      'companyId': await Session.companyId,
      'branchId': await Session.branchId,
    };
    final response = await api.post(context, 'getHairDresser', data);
    final decodedResponse = jsonDecode(response.body);
    return decodedResponse;
  }

  Future getStyles(BuildContext context) async {
    final data = {
      'companyId': await Session.companyId,
      'branchId': await Session.branchId,
    };
    final response = await api.post(context, 'getAllHairStyle', data);
    final decodedResponse = jsonDecode(response.body);
    return decodedResponse;
  }

  Future getHairDresserById(BuildContext context, String id) async {
    Map<String, dynamic> dataValue = {'styleId': id};
    final response = await api.post(context, 'getHairDresserById', dataValue);
    final decodedResponse = jsonDecode(response.body);
    return decodedResponse;
  }

  Future getPayroll(
    BuildContext context, {
    String serviceType = 'hairdressing',
    String? date,
  }) async {
    Map<String, dynamic> dataValue = {
      'companyId': await Session.companyId,
      'branchId': await Session.branchId,
    };
    dataValue['serviceType'] = serviceType;
    if (date != null) dataValue['date'] = date;
    final response = await api.post(
      context,
      'getPayroll',
      dataValue,
      returnErrorResponse: true,
    );
    if (response == null) {
      throw Exception(
        'Unable to load payroll. Check your connection and retry.',
      );
    }
    return decodePayrollResponse(
      response.statusCode,
      response.body,
      serviceType,
    );
  }

  Future reconciliation(BuildContext context) async {
    Map<String, dynamic> dataValue = {
      'companyId': await Session.companyId,
      'branchId': await Session.branchId,
    };
    final response = await api.post(context, 'reconciliation', dataValue);
    final decodedResponse = jsonDecode(response.body);
    return decodedResponse;
  }

  Future getProducts(BuildContext context) async {
    String companyId = dotenv.env['COMPANY_ID'] ?? '1';
    Map<String, dynamic> dataValue = {'companyId': companyId};
    final response = await api.post(context, 'products', dataValue);
    final decodedResponse = jsonDecode(response.body);
    return decodedResponse;
  }

  Future makeOrder(
    BuildContext context,
    String name,
    String phone,
    String hairStyleId,
    String hairDresserId,
    String randomNumber,
  ) => makeMultiServiceOrder(
    context,
    name,
    phone,
    [
      {
        'serviceId': int.parse(hairStyleId),
        'workerId': int.parse(hairDresserId),
      },
    ],
    randomNumber,
    randomNumber,
  );

  Future makeMultiServiceOrder(
    BuildContext context,
    String name,
    String phone,
    List<Map<String, dynamic>> services,
    String receiptNumber,
    String requestId,
  ) async {
    final branchId = await Session.branchId;
    final companyId = await Session.companyId;
    final prefs = await SharedPreferences.getInstance();
    final managerId = prefs.getString('id');
    if (managerId == null)
      throw Exception('Sign in again before creating an order.');
    final shift = await api.post(context, 'startShift', {
      'branchId': branchId,
      'managerId': managerId,
      'managerName': prefs.getString('name') ?? 'Manager',
    });
    if (shift == null || shift.statusCode != 200) {
      throw Exception(
        shift == null
            ? 'Unable to start your shift.'
            : jsonDecode(shift.body)['message'],
      );
    }
    final response = await api.post(context, 'addOrder', {
      'name': name,
      'phone': phone,
      'companyId': companyId,
      'branchId': branchId,
      'managerId': managerId,
      'randomNumber': receiptNumber,
      'requestId': requestId,
      'services': jsonEncode(services),
    });
    if (response == null)
      throw Exception(
        'Unable to confirm the order. Retry to check the same receipt.',
      );
    final result = jsonDecode(response.body);
    if (response.statusCode != 200 || result['order'] == null)
      throw Exception(result['message'] ?? 'Unable to save order.');
    return result;
  }
}
