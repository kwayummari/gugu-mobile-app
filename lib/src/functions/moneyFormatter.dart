import 'package:intl/intl.dart';

final _moneyFormat = NumberFormat('#,##0.##');
String formatMoney(dynamic value) {
  final amount = num.tryParse(value.toString());
  return amount == null || !amount.isFinite
      ? 'Price unavailable'
      : 'TZS ${_moneyFormat.format(amount)}';
}
