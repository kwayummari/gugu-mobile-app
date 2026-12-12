import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:gugu/src/widgets/printableData.dart';

void main() {
  test(
    'the shared renderer accepts a confirmed three-service receipt without changing its amounts',
    () async {
      final order = <String, dynamic>{
        'receiptNumber': '123456',
        'name': 'Customer',
        'phone': '0712345678',
        'date': '2026-12-12',
        'totalAmount': 40000,
        'services': [
          {'name': 'Braids', 'workerName': 'Mary', 'amount': 30000},
          {'name': 'Washing', 'workerName': 'Rose', 'amount': 5000},
          {'name': 'Kuchambua', 'workerName': 'John', 'amount': 5000},
        ],
      };
      final before = jsonEncode(order);
      final bytes = await buildReceiptPdf(order);
      expect(utf8.decode(bytes.take(5).toList()), '%PDF-');
      expect(bytes.length, greaterThan(500));
      expect(jsonEncode(order), before);
    },
  );
}
