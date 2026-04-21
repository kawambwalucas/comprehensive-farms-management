import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/farm_service.dart';

class FarmsListScreen extends StatefulWidget {
  const FarmsListScreen({super.key});

  @override
  State<FarmsListScreen> createState() => _FarmsListScreenState();
}

class _FarmsListScreenState extends State<FarmsListScreen> {
  final String? _uid = AuthService.currentUser?.uid;

  void _showAddFarmDialog() {
    final nameController = TextEditingController();
    final locationController = TextEditingController();
    final areaController = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add New Farm'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Farm Name')),
                TextField(controller: locationController, decoration: const InputDecoration(labelText: 'Location')),
                TextField(
                  controller: areaController, 
                  decoration: const InputDecoration(labelText: 'Total Area (Hectares)'),
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: isLoading ? null : () async {
                if (nameController.text.isEmpty) return;
                setDialogState(() => isLoading = true);
                
                await FarmService.createFarm(
                  farmName: nameController.text.trim(),
                  location: locationController.text.trim(),
                  totalArea: double.tryParse(areaController.text) ?? 0,
                );
                
                if (!context.mounted) return;
                Navigator.pop(context);
              },
              child: isLoading ? const CircularProgressIndicator(strokeWidth: 2) : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Farms'), backgroundColor: Colors.green),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('farms')
            .where('user_id', isEqualTo: _uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.landscape, size: 80, color: Colors.grey),
                  const SizedBox(height: 16),
                  const Text('No farms found. Add your first farm!', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  ElevatedButton(onPressed: _showAddFarmDialog, child: const Text('Create Farm')),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var farm = snapshot.data!.docs[index].data() as Map<String, dynamic>;
              var farmId = snapshot.data!.docs[index].id;
              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.home, color: Colors.white)),
                  title: Text(farm['farm_name'] ?? 'Untitled Farm', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${farm['location'] ?? 'No Location'} • ${farm['total_area'] ?? 0} Ha'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => _confirmDelete(farmId),
                  ),
                  onTap: () {
                    // In a future update, we can set this as the "active" farm
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Selected: ${farm['farm_name']}')));
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddFarmDialog,
        backgroundColor: Colors.green,
        child: const Icon(Icons.add),
      ),
    );
  }

  void _confirmDelete(String id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Farm?'),
        content: const Text('This will remove all associated data.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(onPressed: () async {
            await FarmService.deleteFarm(id);
            if (!context.mounted) return;
            Navigator.pop(context);
          }, child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
  }
}
