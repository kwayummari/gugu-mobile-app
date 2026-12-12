import 'dart:convert';
import 'package:gugu/src/provider/login-provider.dart';
import 'package:gugu/src/widgets/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Api {
  static final http.Client _sharedClient = http.Client();
  final http.Client _client;
  Api({http.Client? client}) : _client = client ?? _sharedClient;
  static String baseUrl = dotenv.env['API_SERVER'] ?? 'http://noapi';

  // Get authentication headers with JWT token
  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('authToken');

    if (token != null && token.isNotEmpty) {
      return {
        'Content-Type': 'application/x-www-form-urlencoded',
        'Authorization': 'Bearer $token',
      };
    }
    return {'Content-Type': 'application/x-www-form-urlencoded'};
  }

  void _handleError(http.Response response) {
    if (response.statusCode != 200 &&
        response.statusCode != 400 &&
        response.statusCode != 300) {
      throw Exception("Something went wrong, Please try again");
    }
  }

  Future<dynamic> get(BuildContext context, String endPoint) async {
    try {
      final headers = await _getHeaders();
      final response = await _client
          .get(Uri.parse("$baseUrl$endPoint"), headers: headers)
          .timeout(Duration(seconds: 5));
      _handleError(response);
      return response;
    } catch (e) {
      if (context.mounted) {
        AppSnackbar(isError: true, response: e.toString()).show(context);
      }
      throw Exception("Something went wrong, Please try again");
    }
  }

  // POST Request
  Future<dynamic> post(
    BuildContext context,
    String endPoint,
    Map<String, dynamic> data, {
    bool returnErrorResponse = false,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await _client
          .post(Uri.parse('$baseUrl$endPoint'), headers: headers, body: data)
          .timeout(Duration(seconds: 10));
      if (!returnErrorResponse) _handleError(response);
      return response;
    } catch (e) {
      if (returnErrorResponse) rethrow;
      if (!context.mounted) return null;
      final myProvider = Provider.of<MyProvider>(context, listen: false);
      if (myProvider.myLoging == true) {
        myProvider.updateLoging(!myProvider.myLoging);
      }
      AppSnackbar(isError: true, response: e.toString()).show(context);
    }
  }

  // PUT Request
  Future<dynamic> put(String endPoint, Map<String, dynamic> data) async {
    try {
      final response = await _client
          .put(Uri.parse("$baseUrl/$endPoint"), body: data)
          .timeout(Duration(seconds: 5));
      _handleError(response);
      return json.decode(response.body);
    } catch (e) {
      throw Exception("Failed to update data");
    }
  }

  // DELETE Request
  Future<dynamic> delete(String endPoint) async {
    try {
      final response = await _client
          .delete(Uri.parse("$baseUrl/$endPoint"))
          .timeout(Duration(seconds: 5));
      _handleError(response);
      return json.decode(response.body);
    } catch (e) {
      throw Exception("Failed to delete data");
    }
  }
}
