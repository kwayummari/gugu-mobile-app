import 'dart:convert';
import 'package:gugu/src/api/apis.dart';
import 'package:gugu/src/utils/session.dart';
import 'package:flutter/material.dart';

class dropdownService {
  final Api api;
  dropdownService({Api? api}) : api = api ?? Api();
  Future dropdownPost(BuildContext context, String endPoint) async {
    final response = await api.post(context, endPoint, {
      'companyId': await Session.companyId,
      'branchId': await Session.branchId,
    }, returnErrorResponse: true);
    if (response == null || response.statusCode != 200) {
      throw Exception('Unable to load choices. Please retry.');
    }
    return jsonDecode(response.body);
  }
}
