import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PaymentReceipt {
  static Future<void> generateReceipt({
    required String contactName,
    required double loanAmount,
    required double paymentAmount,
    required String paymentDate,
    required String paymentMode,
    required double outstandingBalance,
    required String receiptNumber,
    String? notes,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(35),
        build: (context) {
          return pw.Container(
            padding: const pw.EdgeInsets.all(25),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: PdfColors.indigo, width: 2),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(
                  child: pw.Text(
                    'SmartInterestX',
                    style: pw.TextStyle(
                      fontSize: 28,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.indigo,
                    ),
                  ),
                ),
                pw.Center(
                  child: pw.Text(
                    'PAYMENT RECEIPT',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.indigo,
                    ),
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Center(
                  child: pw.Text(
                    'Receipt No: $receiptNumber',
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
                pw.SizedBox(height: 25),
                pw.Divider(),

                receiptRow('Receipt Date', paymentDate),
                receiptRow('Borrower / Lender', contactName),
                receiptRow(
                  'Original Loan Amount',
                  'Rs. ${loanAmount.toStringAsFixed(2)}',
                ),

                pw.Divider(),
                pw.SizedBox(height: 10),

                pw.Text(
                  'PAYMENT DETAILS',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 15,
                    color: PdfColors.indigo,
                  ),
                ),
                pw.SizedBox(height: 12),

                receiptRow(
                  'Payment Amount',
                  'Rs. ${paymentAmount.toStringAsFixed(2)}',
                ),
                receiptRow('Payment Date', paymentDate),
                receiptRow('Payment Mode', paymentMode),
                receiptRow(
                  'Outstanding Principal',
                  'Rs. ${outstandingBalance.toStringAsFixed(2)}',
                ),

                if (notes != null && notes.trim().isNotEmpty)
                  receiptRow('Notes', notes),

                pw.SizedBox(height: 20),
                pw.Divider(),

                pw.Center(
                  child: pw.Text(
                    outstandingBalance == 0
                        ? 'LOAN FULLY SETTLED'
                        : 'PAYMENT RECORDED SUCCESSFULLY',
                    style: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.green,
                      fontSize: 14,
                    ),
                  ),
                ),

                pw.Spacer(),

                pw.Divider(),
                pw.Center(
                  child: pw.Text(
                    'Thank you for using SmartInterestX!',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  static pw.Widget receiptRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 7),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Text(
              label,
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(width: 12),
          pw.Expanded(child: pw.Text(value, textAlign: pw.TextAlign.right)),
        ],
      ),
    );
  }
}
