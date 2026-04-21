import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/livestock_service.dart';

class LivestockListScreen extends StatefulWidget {
  final String farmId;
  const LivestockListScreen({super.key, required this.farmId});

  @override
  State<LivestockListScreen> createState() => _LivestockListScreenState();
}

class _LivestockListScreenState extends State<LivestockListScreen> {
  void _showAddLivestockDialog() {
    final typeController = TextEditingController();
    final breedController = TextEditingController();
    final countController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Livestock'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: typeController, decoration: const InputDecoration(labelText: 'Animal Type (e.g. Cattle)')),
                TextField(controller: breedController, decoration: const InputDecoration(labelText: 'Breed')),
                TextField(controller: countController, decoration: const InputDecoration(labelText: 'Count'), keyboardType: TextInputType.number),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await LivestockService.createLivestock(
                  farmId: widget.farmId,
                  animalType: typeController.text,
                  breed: breedController.text,
                  count: int.tryParse(countController.text) ?? 0,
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
      appBar: AppBar(title: const Text('Livestock'), backgroundColor: Colors.blue),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('livestock')
            .where('farm_id', isEqualTo: widget.farmId)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var animal = snapshot.data!.docs[index].data() as Map<String, dynamic>;
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.pets, color: Colors.blue),
                  title: Text(animal['animal_type'] ?? 'Unknown'),
                  subtitle: Text('${animal['breed']} • Count: ${animal['count']}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => LivestockService.deleteLivestock(snapshot.data!.docs[index].id),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddLivestockDialog,
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add),
      ),
    );
  }
}
