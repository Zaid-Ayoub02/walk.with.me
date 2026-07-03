import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_colors.dart';
import '../../../shared/widgets/design_shell.dart';

class AdminMetricsScreen extends StatelessWidget {
  const AdminMetricsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Global Metrics'),
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
      ),
      body: DesignShell(
        padding: EdgeInsets.zero,
        child: SingleChildScrollView(
          child: Column(
            children: [
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('walks').snapshots(),
                builder: (context, snapshot) {
                  int total = snapshot.data?.size ?? 0;
                  int completed = snapshot.data?.docs.where((d) => d.get('status') == 'completed').length ?? 0;
                  return _MetricSummary(
                    title: 'Walk Stats',
                    metrics: {
                      'Total Walks': total.toString(),
                      'Completed': completed.toString(),
                      'Completion Rate': total > 0 ? '${((completed / total) * 100).toStringAsFixed(1)}%' : '0%',
                    },
                  );
                },
              ),
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('users').snapshots(),
                builder: (context, snapshot) {
                  return _MetricSummary(
                    title: 'User Base',
                    metrics: {
                      'Total Registered': (snapshot.data?.size ?? 0).toString(),
                    },
                  );
                },
              ),
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: SectionHeader(icon: Icons.history, title: 'Recent CU Credits'),
              ),
              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance.collection('cu_history').orderBy('createdAt', descending: true).limit(20).snapshots(),
                builder: (context, snapshot) {
                  final docs = snapshot.data?.docs ?? [];
                  return Column(
                    children: docs.map((doc) {
                      final data = doc.data();
                      final time = (data['createdAt'] as Timestamp?)?.toDate();
                      return DesignCard(
                        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                        child: ListTile(
                          title: Text('User: ${data['userId']}'),
                          subtitle: Text('Minutes: ${data['creditedMinutes']}'),
                          trailing: Text(time != null ? DateFormat.Md().format(time) : ''),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricSummary extends StatelessWidget {
  final String title;
  final Map<String, String> metrics;

  const _MetricSummary({required this.title, required this.metrics});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: title,
      margin: const EdgeInsets.all(16),
      children: metrics.entries.map((e) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(e.key, style: const TextStyle(color: AppColors.mutedText)),
            Text(e.value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          ],
        ),
      )).toList(),
    );
  }
}
