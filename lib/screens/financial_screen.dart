import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../services/financial_service.dart';

class FinancialScreen extends StatefulWidget {
  final String farmId;
  const FinancialScreen({super.key, required this.farmId});

  @override
  State<FinancialScreen> createState() => _FinancialScreenState();
}

class _FinancialScreenState extends State<FinancialScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final NumberFormat _currencyFormat = NumberFormat('#,##0.00');
  final DateFormat _dateFormat = DateFormat('dd MMM yyyy');

  void _showAddTransactionDialog() {
    final titleController = TextEditingController();
    final amountController = TextEditingController();
    bool isIncome = true;
    String category = 'Sales';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Transaction'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Text('Expense'),
                    Switch(value: isIncome, onChanged: (v) => setDialogState(() => isIncome = v)),
                    const Text('Income'),
                  ],
                ),
                TextField(controller: titleController, decoration: const InputDecoration(labelText: 'Title (e.g. Maize Sale)')),
                TextField(controller: amountController, decoration: const InputDecoration(labelText: 'Amount (K)'), keyboardType: TextInputType.number),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  items: ['Sales', 'Feed', 'Medicine', 'Labor', 'Seeds', 'Other']
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => category = v!),
                  decoration: const InputDecoration(labelText: 'Category'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                final amount = double.tryParse(amountController.text) ?? 0;
                final title = titleController.text.trim();

                if (title.isEmpty || amount <= 0) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Enter a valid title and amount greater than 0.')),
                    );
                  }
                  return;
                }

                await FinancialService.addTransaction(
                  farmId: widget.farmId,
                  title: title,
                  amount: amount,
                  isIncome: isIncome,
                  categoryId: category,
                );
                if (!context.mounted) return;
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Farm Finances'), backgroundColor: Colors.green),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db.collection('financial_transactions')
            .where('farm_id', isEqualTo: widget.farmId)
            .orderBy('transaction_date', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          final transactions = snapshot.data!.docs;
          double balance = 0;
          for (var doc in transactions) {
            final data = doc.data() as Map<String, dynamic>;
            balance += (data['type'] == 'income' ? 1 : -1) * (data['amount'] ?? 0);
          }

          return Column(
            children: [
              _buildBalanceCard(balance),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    final tx = transactions[index].data() as Map<String, dynamic>;
                    final isInc = tx['type'] == 'income';
                    final rawDate = tx['transaction_date'];
                    DateTime? date;
                    if (rawDate is String) {
                      date = DateTime.tryParse(rawDate);
                    } else if (rawDate is Timestamp) {
                      date = rawDate.toDate();
                    }

                    final category = tx['category_id'] ?? 'General';
                    final dateLabel = date != null ? _dateFormat.format(date) : 'No date';
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isInc ? Colors.green.withValues(alpha: 0.1) : Colors.red.withValues(alpha: 0.1),
                          child: Icon(isInc ? Icons.add : Icons.remove, color: isInc ? Colors.green : Colors.red),
                        ),
                        title: Text(tx['title'] ?? 'Transaction'),
                        subtitle: Text('$category • $dateLabel'),
                        trailing: Text(
                          '${isInc ? '+' : '-'} K${_currencyFormat.format((tx['amount'] ?? 0).toDouble())}',
                          style: TextStyle(fontWeight: FontWeight.bold, color: isInc ? Colors.green : Colors.red),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTransactionDialog,
        backgroundColor: Colors.green,
        child: const Icon(Icons.account_balance_wallet),
      ),
    );
  }

  Widget _buildBalanceCard(double balance) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.green,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(
        children: [
          const Text('CURRENT BALANCE', style: TextStyle(color: Colors.white70, fontSize: 12)),
          const SizedBox(height: 8),
          Text('K ${_currencyFormat.format(balance)}',
              style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
