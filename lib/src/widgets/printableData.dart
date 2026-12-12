import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:gugu/src/functions/moneyFormatter.dart';

/// Render confirmed server receipt values without recalculating prices.
Future<Uint8List> buildReceiptPdf(Map<String, dynamic> order) async {
  final document = pw.Document();
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat(58 * PdfPageFormat.mm, 240 * PdfPageFormat.mm),
      margin: const pw.EdgeInsets.all(8),
      build:
          (_) => [
            pw.Text(
              'GUGU BEAUTY SALOON',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Text('Receipt: ${order['receiptNumber']}'),
            pw.Text('Customer: ${order['name']}'),
            pw.Text('Phone: ${order['phone']}'),
            pw.Text('Business date: ${order['date']}'),
            pw.Divider(),
            ...List<Map<String, dynamic>>.from(order['services']).expand(
              (line) => [
                pw.Text('${line['name']}'),
                pw.Text('Worker: ${line['workerName']}'),
                pw.Text(formatMoney(line['amount'])),
                pw.SizedBox(height: 6),
              ],
            ),
            pw.Divider(),
            pw.Text(
              'TOTAL: ${formatMoney(order['totalAmount'])}',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.Text('Thank you for choosing Gugu Beauty Saloon.'),
          ],
    ),
  );
  return document.save();
}
