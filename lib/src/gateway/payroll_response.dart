import 'dart:convert';

/// A failed or incompatible response must never be presented as zero payroll.
Map<String, dynamic> decodePayrollResponse(
  int statusCode,
  String body,
  String serviceType,
) {
  dynamic decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    throw Exception(
      'The payroll server returned an invalid response. Please retry.',
    );
  }
  if (decoded is! Map<String, dynamic>) {
    throw Exception(
      'The payroll server returned an invalid response. Please retry.',
    );
  }
  if (statusCode != 200) {
    throw Exception(
      decoded['message'] ?? 'Unable to load payroll. Please retry.',
    );
  }
  if (decoded['payroll'] is! List ||
      (decoded['payroll'] as List).any((row) => row is! Map<String, dynamic>)) {
    throw Exception(
      'Payroll data is missing from the server response. Please retry.',
    );
  }
  final returnedType = decoded['serviceType'];
  if (returnedType != serviceType &&
      !(returnedType == null && serviceType == 'hairdressing')) {
    throw Exception(
      'The server did not return payroll for this service category. Please update the backend and retry.',
    );
  }
  return decoded;
}
