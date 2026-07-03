import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../shared/widgets/design_shell.dart';

class AdminWalksScreen extends StatefulWidget {
  const AdminWalksScreen({super.key});

  @override
  State<AdminWalksScreen> createState() => _AdminWalksScreenState();
}

class _AdminWalksScreenState extends State<AdminWalksScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Walk Management'),
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
      ),
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('walks').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));

            final docs = snapshot.data?.docs ?? [];
            docs.sort((a, b) {
              final aTime = (a.data()['startTime'] as Timestamp?)?.toDate() ?? DateTime(0);
              final bTime = (b.data()['startTime'] as Timestamp?)?.toDate() ?? DateTime(0);
              return bTime.compareTo(aTime);
            });

            return ListView.builder(
              itemCount: docs.length,
              itemBuilder: (context, index) {
                final data = docs[index].data();
                final walkId = docs[index].id;
                final startTime = (data['startTime'] as Timestamp?)?.toDate();

                return DesignCard(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: ListTile(
                    title: Text(
                      '${data['meetingPoint']} - ${data['status']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      startTime != null
                        ? DateFormat.yMMMd().add_jm().format(startTime)
                        : 'No time set'
                    ),
                    trailing: const Icon(Icons.settings),
                    onTap: () => _manageWalk(context, walkId, data),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _manageWalk(BuildContext context, String walkId, Map<String, dynamic> data) {
    String status = data['status'] ?? 'open';
    final meetingPointController = TextEditingController(text: data['meetingPoint']);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20, right: 20, top: 20
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Manage Walk', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              DropdownButtonFormField<String>(
                value: AppConstants.meetingPoints.contains(data['meetingPoint']) ? data['meetingPoint'] : AppConstants.meetingPoints.first,
                items: AppConstants.meetingPoints.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (val) => setModalState(() => data['meetingPoint'] = val),
                decoration: const InputDecoration(labelText: 'Meeting Point'),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: status,
                items: ['proposed', 'open', 'scheduled', 'active', 'completed', 'cancelled']
                    .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (val) => setModalState(() => status = val!),
                decoration: const InputDecoration(labelText: 'Status'),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _deleteWalk(context, walkId),
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Delete Walk'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        await FirebaseFirestore.instance.collection('walks').doc(walkId).update({
                          'status': status,
                          'meetingPoint': data['meetingPoint'],
                          'updatedAt': Timestamp.now(),
                        });
                        Navigator.pop(context);
                      },
                      child: const Text('Update Walk'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteWalk(BuildContext context, String walkId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Permanently remove this walk record?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('walks').doc(walkId).delete();
              Navigator.pop(context);
              Navigator.pop(context);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
