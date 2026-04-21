import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/labor_service.dart';

class LaborManagementScreen extends StatefulWidget {
  const LaborManagementScreen({super.key});

  @override
  State<LaborManagementScreen> createState() => _LaborManagementScreenState();
}

class _LaborManagementScreenState extends State<LaborManagementScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  String? _farmId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initFarm();
  }

  Future<void> _initFarm() async {
    final userInfo = await AuthService.getUserInfo();
    if (!mounted) return;
    setState(() {
      _farmId = userInfo?['farm_id']?.toString() ?? '1';
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_farmId == null) return const Scaffold(body: Center(child: Text('No farm selected')));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Labor Management'),
        backgroundColor: Colors.teal,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _db.collection('labor_records')
            .where('farm_id', isEqualTo: _farmId)
            .orderBy('work_date', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final records = snapshot.data?.docs ?? [];
          
          return Column(
            children: [
              _buildSummaryHeader(records),
              Expanded(
                child: records.isEmpty
                    ? const Center(child: Text('No labor records found.'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: records.length,
                        itemBuilder: (context, index) {
                          final record = records[index].data() as Map<String, dynamic>;
                          final id = records[index].id;
                          return _buildLaborCard(record, id);
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddRecordDialog(context),
        backgroundColor: Colors.teal,
        heroTag: 'addLaborBtn',
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildSummaryHeader(List<QueryDocumentSnapshot> records) {
    double totalHours = 0;
    double totalCost = 0;

    for (var doc in records) {
      final data = doc.data() as Map<String, dynamic>;
      totalHours += (data['hours_worked'] ?? 0).toDouble();
      totalCost += (data['total_cost'] ?? 0).toDouble();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Colors.teal.withValues(alpha: 0.1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildSummaryItem('Total Hours', totalHours.toStringAsFixed(1), Icons.timer),
          _buildSummaryItem('Total Cost', 'K ${totalCost.toStringAsFixed(0)}', Icons.payments),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.teal),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _buildLaborCard(Map<String, dynamic> record, String id) {
    String formattedDate = 'No Date';
    try {
      final date = DateTime.parse(record['work_date'].toString());
      formattedDate = DateFormat('MMM dd, yyyy').format(date);
    } catch (_) {}

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Colors.teal,
          child: Icon(Icons.person, color: Colors.white),
        ),
        title: Text(record['worker_name'] ?? 'Unknown Worker',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('$formattedDate • ${record['work_type']}'),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${record['hours_worked']} hrs',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            Text('K ${record['total_cost']}',
                style: const TextStyle(color: Colors.green, fontSize: 12)),
          ],
        ),
        onLongPress: () => _confirmDelete(id),
      ),
    );
  }

  void _showAddRecordDialog(BuildContext context) {
    final nameController = TextEditingController();
    final hoursController = TextEditingController();
    final rateController = TextEditingController();
    String workType = 'General';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Labor Record'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Worker Name')),
                TextField(controller: hoursController, decoration: const InputDecoration(labelText: 'Hours Worked'), keyboardType: TextInputType.number),
                TextField(controller: rateController, decoration: const InputDecoration(labelText: 'Hourly Rate (K)'), keyboardType: TextInputType.number),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: workType,
                  items: ['General', 'Planting', 'Harvesting', 'Maintenance']
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(),
                  onChanged: (val) => setDialogState(() => workType = val!),
                  decoration: const InputDecoration(labelText: 'Work Type'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (nameController.text.isNotEmpty) {
                  final hours = double.tryParse(hoursController.text) ?? 0;
                  final rate = double.tryParse(rateController.text) ?? 0;
                  await LaborRecordService.createLaborRecord(
                    farmId: _farmId!,
                    workerName: nameController.text.trim(),
                    workDate: DateTime.now().toIso8601String(),
                    hoursWorked: hours,
                    workType: workType,
                    hourlyRate: rate,
                    totalCost: hours * rate,
                  );
                  if (!context.mounted) return;
                  Navigator.pop(context);
                }
              },
              child: const Text('Save Record'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Record?'),
        content: const Text('Are you sure you want to remove this labor record?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await LaborRecordService.deleteLaborRecord(id);
              if (!context.mounted) return;
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
