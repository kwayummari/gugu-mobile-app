import 'package:intl/intl.dart';

final _moneyFormat = NumberFormat('#,##0.##');
String formatMoney(dynamic value, {bool showCurrency = true}) {
  final amount = num.tryParse(value.toString());
  return amount == null || !amount.isFinite
      ? 'Price unavailable'
      : '${showCurrency ? 'TZS ' : ''}${_moneyFormat.format(amount)}';
}
