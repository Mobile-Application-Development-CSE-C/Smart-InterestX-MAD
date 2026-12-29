import 'package:flutter/material.dart';
import 'database/database_helper.dart';

class LoanHistoryScreen extends StatefulWidget {
  const LoanHistoryScreen({super.key});

  @override
  State<LoanHistoryScreen> createState() => _LoanHistoryScreenState();
}

class _LoanHistoryScreenState extends State<LoanHistoryScreen> {
  List<Map<String, dynamic>> loans = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadLoans();
  }

  Future<void> loadLoans() async {
    final savedLoans = await DatabaseHelper.instance.getLoans();

    if (!mounted) return;

    setState(() {
      loans = savedLoans;
      isLoading = false;
    });
  }

  // Calculate simple interest
  double calculateInterest(Map<String, dynamic> loan) {
    final principal = (loan['amount'] as num).toDouble();
    final rate = (loan['interest_rate'] as num).toDouble();

    final loanDate = DateTime.tryParse(loan['loan_date'].toString());

    if (loanDate == null) return 0;

    final today = DateTime.now();

    // Ignore the time portion when calculating days
    final startDate = DateTime(loanDate.year, loanDate.month, loanDate.day);

    final currentDate = DateTime(today.year, today.month, today.day);

    final days = currentDate.difference(startDate).inDays;

    if (days <= 0) return 0;

    final interestType = loan['interest_type'].toString();

    double timePeriod;

    if (interestType == 'Monthly') {
      timePeriod = days / 30;
    } else {
      timePeriod = days / 365;
    }

    return principal * rate * timePeriod / 100;
  }

  // Calculate total amount
  double calculateTotalAmount(Map<String, dynamic> loan) {
    final principal = (loan['amount'] as num).toDouble();
    final interest = calculateInterest(loan);

    return principal + interest;
  }

  // Format currency
  String formatAmount(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  String formatDate(dynamic value) {
    if (value == null) return 'Not selected';

    final date = DateTime.tryParse(value.toString());

    if (date == null) return 'Not available';

    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Loan History'),
        backgroundColor: const Color(0xFF168653),
        foregroundColor: Colors.white,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : loans.isEmpty
          ? const Center(
              child: Text(
                'No loans found.\nAdd your first loan!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18),
              ),
            )
          : RefreshIndicator(
              onRefresh: loadLoans,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: loans.length,
                itemBuilder: (context, index) {
                  final loan = loans[index];

                  final principal = (loan['amount'] as num).toDouble();

                  final interest = calculateInterest(loan);

                  final totalAmount = calculateTotalAmount(loan);

                  final loanType = loan['loan_type']?.toString() ?? 'Given';

                  final totalLabel = loanType == 'Given'
                      ? 'Total Receivable'
                      : 'Total Payable';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    elevation: 3,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.person,
                                color: Color(0xFF168653),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  loan['contact_name']?.toString() ??
                                      'Unknown Contact',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Chip(
                                label: Text(loanType),
                                backgroundColor: const Color(0xFFE0F2E9),
                              ),
                            ],
                          ),

                          const Divider(),

                          Text(
                            'Principal Amount: ${formatAmount(principal)}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),

                          const SizedBox(height: 8),

                          Text('Interest Rate: ${loan['interest_rate']}%'),

                          Text('Interest Type: ${loan['interest_type']}'),

                          Text('Loan Date: ${formatDate(loan['loan_date'])}'),

                          Text('Due Date: ${formatDate(loan['due_date'])}'),

                          const Divider(),

                          const Text(
                            'Interest Calculation',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF168653),
                            ),
                          ),

                          const SizedBox(height: 10),

                          Text(
                            'Accumulated Interest: ${formatAmount(interest)}',
                            style: const TextStyle(fontSize: 15),
                          ),

                          const SizedBox(height: 8),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE0F2E9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  totalLabel,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  formatAmount(totalAmount),
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF168653),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
