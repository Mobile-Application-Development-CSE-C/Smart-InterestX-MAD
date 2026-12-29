import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'payment_receipt.dart';
import 'notification_service.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  List<Map<String, dynamic>> loans = [];
  List<Map<String, dynamic>> payments = [];

  int? selectedLoanId;
  double outstandingBalance = 0;

  final amountController = TextEditingController();
  final notesController = TextEditingController();

  DateTime selectedDate = DateTime.now();
  String selectedMode = 'Cash';

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadLoans();
  }

  @override
  void dispose() {
    amountController.dispose();
    notesController.dispose();
    super.dispose();
  }

  Future<void> loadLoans() async {
    final data = await DatabaseHelper.instance.getLoans();

    if (!mounted) return;

    setState(() {
      loans = data;
      isLoading = false;
    });
  }

  Future<void> loadPayments() async {
    if (selectedLoanId == null) return;

    final loan = loans.firstWhere((item) => item['id'] == selectedLoanId);

    final paymentData = await DatabaseHelper.instance.getPaymentsByLoan(
      selectedLoanId!,
    );

    final balance = await DatabaseHelper.instance.getOutstandingBalance(
      loanId: selectedLoanId!,
      totalLoanAmount: (loan['amount'] as num).toDouble(),
    );

    if (!mounted) return;

    setState(() {
      payments = paymentData;
      outstandingBalance = balance;
    });
  }

  Future<void> savePayment() async {
    if (selectedLoanId == null) {
      showMessage('Please select a loan.');
      return;
    }

    final amount = double.tryParse(amountController.text.trim());

    if (amount == null || amount <= 0) {
      showMessage('Please enter a valid payment amount.');
      return;
    }

    if (amount > outstandingBalance) {
      showMessage('Payment cannot exceed the outstanding principal.');
      return;
    }

    setState(() => isSaving = true);

    try {
      await DatabaseHelper.instance.addPayment(
        loanId: selectedLoanId!,
        amount: amount,
        paymentDate: selectedDate.toIso8601String().split('T')[0],
        paymentMode: selectedMode,
        notes: notesController.text.trim(),
      );

      await NotificationService.showNotification(
        title: 'Payment Completed Successfully',
        body:
            'Your payment of ₹${amount.toStringAsFixed(2)} has been recorded successfully.',
      );

      amountController.clear();
      notesController.clear();

      await loadPayments();

      if (!mounted) return;

      setState(() => isSaving = false);
      showMessage('Payment saved successfully!');
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      showMessage('Unable to save payment: $e');
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Management'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : loans.isEmpty
          ? const Center(
              child: Text('No loans available. Please add a loan first.'),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Loan',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),

                  DropdownButtonFormField<int>(
                    initialValue: selectedLoanId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Choose Borrower / Lender',
                    ),
                    items: loans.map((loan) {
                      return DropdownMenuItem<int>(
                        value: loan['id'] as int,
                        child: Text(
                          '${loan['contact_name']} - '
                          '${loan['loan_type']} - '
                          '₹${loan['amount']}',
                        ),
                      );
                    }).toList(),
                    onChanged: (value) async {
                      setState(() {
                        selectedLoanId = value;
                        payments = [];
                        outstandingBalance = 0;
                      });
                      await loadPayments();
                    },
                  ),

                  if (selectedLoanId != null) ...[
                    const SizedBox(height: 20),

                    Card(
                      color: outstandingBalance == 0
                          ? Colors.green.shade50
                          : Colors.indigo.shade50,
                      child: ListTile(
                        title: Text(
                          outstandingBalance == 0
                              ? 'Loan Status'
                              : 'Outstanding Principal',
                        ),
                        subtitle: Text(
                          outstandingBalance == 0
                              ? 'All principal payments completed'
                              : 'After deducting recorded payments',
                        ),
                        trailing: outstandingBalance == 0
                            ? const Text(
                                'FULLY PAID',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green,
                                ),
                              )
                            : Text(
                                '₹${outstandingBalance.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.indigo,
                                ),
                              ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Record New Payment',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Payment Amount (₹)',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.currency_rupee),
                      ),
                    ),

                    const SizedBox(height: 15),

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Payment Date'),
                      subtitle: Text(formatDate(selectedDate)),
                      trailing: IconButton(
                        icon: const Icon(Icons.calendar_month),
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2000),
                            lastDate: DateTime.now(),
                          );

                          if (date != null) {
                            setState(() => selectedDate = date);
                          }
                        },
                      ),
                    ),

                    const SizedBox(height: 10),

                    DropdownButtonFormField<String>(
                      initialValue: selectedMode,
                      decoration: const InputDecoration(
                        labelText: 'Payment Mode',
                        border: OutlineInputBorder(),
                      ),
                      items: ['Cash', 'UPI', 'Bank Transfer', 'Cheque'].map((
                        mode,
                      ) {
                        return DropdownMenuItem(value: mode, child: Text(mode));
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => selectedMode = value);
                        }
                      },
                    ),

                    const SizedBox(height: 15),

                    TextField(
                      controller: notesController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Notes (Optional)',
                        border: OutlineInputBorder(),
                      ),
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: (isSaving || outstandingBalance <= 0)
                            ? null
                            : savePayment,
                        icon: const Icon(Icons.save),
                        label: Text(isSaving ? 'Saving...' : 'Save Payment'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.indigo,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.all(15),
                        ),
                      ),
                    ),

                    const SizedBox(height: 25),

                    const Text(
                      'Payment History',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 10),

                    if (payments.isEmpty)
                      const Text('No payments recorded yet.')
                    else
                      ...payments.map((payment) {
                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.payments),
                            ),
                            title: Text(
                              '₹${(payment['amount'] as num).toStringAsFixed(2)}',
                            ),
                            subtitle: Text(
                              'Date: ${payment['payment_date']}\n'
                              'Mode: ${payment['payment_mode']}\n'
                              '${payment['notes'] ?? ''}',
                            ),
                            isThreeLine: true,
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.picture_as_pdf,
                                color: Colors.red,
                              ),
                              tooltip: 'Generate Receipt',
                              onPressed: () async {
                                final loan = loans.firstWhere(
                                  (item) => item['id'] == selectedLoanId,
                                );

                                final allPayments = await DatabaseHelper
                                    .instance
                                    .getPaymentsByLoan(selectedLoanId!);

                                final paymentId = (payment['id'] as num)
                                    .toInt();

                                final paidThroughThisPayment = allPayments
                                    .where(
                                      (p) =>
                                          (p['id'] as num).toInt() <= paymentId,
                                    )
                                    .fold<double>(
                                      0,
                                      (sum, p) =>
                                          sum + (p['amount'] as num).toDouble(),
                                    );

                                final principal = (loan['amount'] as num)
                                    .toDouble();

                                final balanceAfterPayment =
                                    (principal - paidThroughThisPayment).clamp(
                                      0.0,
                                      double.infinity,
                                    );

                                final receiptNumber =
                                    'SIX-${paymentId.toString().padLeft(6, '0')}';

                                await PaymentReceipt.generateReceipt(
                                  receiptNumber: receiptNumber,
                                  contactName: loan['contact_name'].toString(),
                                  loanAmount: principal,
                                  paymentAmount: (payment['amount'] as num)
                                      .toDouble(),
                                  paymentDate: payment['payment_date']
                                      .toString(),
                                  paymentMode: payment['payment_mode']
                                      .toString(),
                                  outstandingBalance: balanceAfterPayment,
                                  notes: payment['notes']?.toString(),
                                );
                              },
                            ),
                          ),
                        );
                      }),
                  ],
                ],
              ),
            ),
    );
  }
}
