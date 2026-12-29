import 'package:flutter/material.dart';
import 'database/database_helper.dart';
import 'notification_service.dart';

class AddLoanScreen extends StatefulWidget {
  const AddLoanScreen({super.key});

  @override
  State<AddLoanScreen> createState() => _AddLoanScreenState();
}

class _AddLoanScreenState extends State<AddLoanScreen> {
  final _formKey = GlobalKey<FormState>();

  int? selectedContactId;
  List<Map<String, dynamic>> contacts = [];
  bool isLoadingContacts = true;

  String loanType = 'Given';
  String interestType = 'Monthly';

  final amountController = TextEditingController();
  final interestController = TextEditingController();

  DateTime loanDate = DateTime.now();
  DateTime? dueDate;

  @override
  void initState() {
    super.initState();
    loadContacts();
  }

  Future<void> loadContacts() async {
    final savedContacts = await DatabaseHelper.instance.getContacts();

    if (!mounted) return;

    setState(() {
      contacts = savedContacts;
      isLoadingContacts = false;
    });
  }

  @override
  void dispose() {
    amountController.dispose();
    interestController.dispose();
    super.dispose();
  }

  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Loan'),
        backgroundColor: const Color(0xFF168653),
        foregroundColor: Colors.white,
      ),
      body: isLoadingContacts
          ? const Center(child: CircularProgressIndicator())
          : contacts.isEmpty
          ? const Center(
              child: Text(
                'No contacts available.\nPlease add a contact first.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Loan Details',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    DropdownButtonFormField<int>(
                      initialValue: selectedContactId,
                      decoration: const InputDecoration(
                        labelText: 'Select Borrower / Lender',
                        border: OutlineInputBorder(),
                      ),
                      items: contacts.map((contact) {
                        return DropdownMenuItem<int>(
                          value: contact['id'] as int,
                          child: Text(
                            '${contact['name']} '
                            '(${contact['contact_type']})',
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedContactId = value;
                        });
                      },
                      validator: (value) {
                        if (value == null) {
                          return 'Please select a contact';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: loanType,
                      decoration: const InputDecoration(
                        labelText: 'Loan Type',
                        border: OutlineInputBorder(),
                      ),
                      items: ['Given', 'Taken'].map((type) {
                        return DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => loanType = value);
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: amountController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Loan Amount (₹)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter loan amount';
                        }

                        final amount = double.tryParse(value.trim());

                        if (amount == null || amount <= 0) {
                          return 'Enter a valid amount';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: interestController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Interest Rate (%)',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter interest rate';
                        }

                        final rate = double.tryParse(value.trim());

                        if (rate == null || rate < 0) {
                          return 'Enter a valid interest rate';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      initialValue: interestType,
                      decoration: const InputDecoration(
                        labelText: 'Interest Calculation Type',
                        border: OutlineInputBorder(),
                      ),
                      items: ['Monthly', 'Yearly'].map((type) {
                        return DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            interestType = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 24),

                    const Text(
                      'Loan Dates',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 12),

                    ListTile(
                      title: const Text('Loan Date'),
                      subtitle: Text(formatDate(loanDate)),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () async {
                        final pickedDate = await showDatePicker(
                          context: context,
                          initialDate: loanDate,
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                        );

                        if (pickedDate != null) {
                          setState(() {
                            loanDate = pickedDate;
                            if (dueDate != null &&
                                dueDate!.isBefore(loanDate)) {
                              dueDate = null;
                            }
                          });
                        }
                      },
                    ),

                    ListTile(
                      title: const Text('Due Date (Optional)'),
                      subtitle: Text(
                        dueDate == null ? 'Not selected' : formatDate(dueDate!),
                      ),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () async {
                        final pickedDate = await showDatePicker(
                          context: context,
                          initialDate: dueDate ?? loanDate,
                          firstDate: loanDate,
                          lastDate: DateTime(2100),
                        );

                        if (pickedDate != null) {
                          setState(() {
                            dueDate = pickedDate;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (!_formKey.currentState!.validate()) {
                            return;
                          }

                          try {
                            await DatabaseHelper.instance.addLoan(
                              contactId: selectedContactId!,
                              amount: double.parse(
                                amountController.text.trim(),
                              ),
                              interestRate: double.parse(
                                interestController.text.trim(),
                              ),
                              loanDate: loanDate.toIso8601String(),
                              dueDate: dueDate?.toIso8601String(),
                              interestType: interestType,
                              loanType: loanType,
                            );

                            await NotificationService.showNotification(
                              title: 'Loan Created Successfully',
                              body:
                                  'Your new $loanType loan has been added to SmartInterestX.',
                            );

                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Loan saved successfully!'),
                                backgroundColor: Colors.green,
                              ),
                            );

                            Navigator.pop(context);
                          } catch (e) {
                            if (!context.mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Error saving loan: $e')),
                            );
                          }
                        },
                        child: const Text('Continue'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
